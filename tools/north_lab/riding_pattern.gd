extends RefCounted
# New panels grow from the 40-point neck and arm openings of the fitted
# CC0 knit. Work in bind space. The hands, face, skeleton and live body
# channels stay untouched, and the cuffs follow both forearm twist bones.
const Ease=preload("res://wardrobe_fit.gd")
static var patterns={}
var mesh:Array
var joint
var style:int
var border
var narrow:bool

static func make(out,source,female,id):
	var key=Vector2i(int(female),id)
	if key not in patterns:
		var tailor=new()
		patterns[key]=tailor.build(source,female,id)
	var arrays=patterns[key]
	var neutral=[]
	neutral.resize(Mesh.ARRAY_MAX)
	for index in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT]:neutral[index]=arrays[index]
	var shape=[]
	shape.resize(out.get_blend_shape_count())
	shape.fill(neutral)
	return [arrays,shape]

func point(name_):
	return joint.skin.get_bind_pose(joint.joints[name_]).affine_inverse().origin

func build(source,female,id):
	narrow=female
	style=id
	joint=source[2]
	var cloth=source[0]
	var leg=id==5
	var index=source[1].Denim if leg else source[1].Cotton
	mesh=Ease.panel(cloth,index)[0]
	Ease.hinge(mesh,joint.joints,leg)
	border=Ease.border(cloth,index)
	var loops=[] if leg else rims()
	if not leg:unturn(loops)
	var v=mesh[Mesh.ARRAY_VERTEX]
	var coords=PackedColorArray()
	var uv=PackedVector2Array()
	for i in v.size():
		var p=v[i]
		var x=absf(p.x)
		if leg:
			# Place a curved pad over each knee, clear of the trouser fly.
			var rise=1.-smoothstep(.043,.12,absf(p.y-.466))
			p.z+=.011*rise*smoothstep(-.048,.012,p.z)
		else:
			var size_=[0.,.013,.009,-.006,.017][style]
			var sleeve=smoothstep(.164,.239,x)
			var trim=smoothstep(1.002,1.101,p.y)*(1.-smoothstep(1.386,1.474,p.y))
			var body=1.-sleeve
			var dist=clampf((p.y-.93)/.17,.0,1.)
			var belt=(1.-dist)*body
			var upper=body*trim
			var across=size_*(.76+.24*trim)
			if style==3:
				across=upper*size_
				p.z-=.005*smoothstep(.022,.07,p.z)*trim*body
			else:
				across+=.003*upper
				p.y-=belt*[.0,.027,.009,.0,.016][style]
				# Narrow hem on the blouson, broad lapel on the leather.
				if style==4:across+=.008*trim-.005*belt
				if style==1:p.z+=.006*(1.-smoothstep(.096,.124,x))*smoothstep(.001,.023,p.z)*smoothstep(1.273,1.365,p.y)
			p.x+=signf(p.x)*across*(1.-sleeve)*smoothstep(.036,.149,x)
			p.z+=across*(smoothstep(-.163,.024,p.z)*2.-1.)*(1.-sleeve)
			# Join the extended sleeves without moving the shoulder socket.
			var elbow=point("lowerarm_l" if p.x>0. else "lowerarm_r")
			var axis=Vector3(signf(p.x)*.7,-.714,.03)
			var arm=(p-elbow).slide(axis.normalized()).normalized()
			p+=arm*sleeve*size_*.68
			if style==2:p+=arm*.004*sleeve*smoothstep(1.33,1.38,p.y)
		v[i]=p
		coords.append(Color(absf(p.x),p.y*.5,p.z+.5,border[i]))
		uv.append(Vector2(p.x,p.y))
	mesh[Mesh.ARRAY_VERTEX]=v
	mesh[Mesh.ARRAY_COLOR]=coords
	mesh[Mesh.ARRAY_TEX_UV2]=uv
	for ring in loops:
		if ring[1].y>1.432:neckline(ring[0])
		elif absf(ring[1].x)>.213:sleeve(ring[0],ring[1].x)
	if id in [1,2,4]:
		preload("res://riding_trim.gd").new().build(self)
	return mesh

# Join UV splits by identical bind point. Keep original vertex indices at
# the opening. Every new face runs counter to the shared edge.
func rims():
	var pts=mesh[Mesh.ARRAY_VERTEX]
	var ind=mesh[Mesh.ARRAY_INDEX]
	var edges={}
	for i in range(0,ind.size(),3):
		for j in 3:
			var a=ind[i+j]
			var b=ind[i+(j+1)%3]
			var key=[pts[a],pts[b]] if pts[a]<pts[b] else [pts[b],pts[a]]
			if key in edges:edges.erase(key)
			else:edges[key]=Vector2i(a,b)
	var following={}
	for pair in edges.values():following[pts[pair.x]]=pair
	var loops=[]
	for origin in following.keys():
		if not origin in following:continue
		var cursor=origin
		var ring=[]
		var center=Vector3.ZERO
		while cursor in following:
			var next=following[cursor]
			ring.append(next.x)
			following.erase(cursor)
			center+=cursor
			cursor=pts[next.y]
		assert(cursor==origin)
		loops.append([ring,center/ring.size()])
	return loops

func add(p,n,weights,joints,st,trim):
	var i=mesh[Mesh.ARRAY_VERTEX].size()
	mesh[Mesh.ARRAY_VERTEX].append(p)
	mesh[Mesh.ARRAY_NORMAL].append(n)
	var tan=Vector3.FORWARD.cross(n).normalized() if absf(n.z)<.913 else Vector3.UP.cross(n).normalized()
	mesh[Mesh.ARRAY_TANGENT].append_array(PackedFloat32Array([tan.x,tan.y,tan.z,1.]))
	mesh[Mesh.ARRAY_BONES].append_array(joints)
	mesh[Mesh.ARRAY_WEIGHTS].append_array(weights)
	mesh[Mesh.ARRAY_TEX_UV].append(st)
	mesh[Mesh.ARRAY_TEX_UV2].append(Vector2(p.x,p.y))
	mesh[Mesh.ARRAY_COLOR].append(Color(absf(p.x),p.y*.5,p.z+.5,trim))
	return i

# The cotton base has a 5 mm turned-under edge. Flatten the turn and
# continue the upper arm normals before fitting a long sleeve. Include
# duplicated positions along the UV seam without welding the texture.
func unturn(loops):
	var pts=mesh[Mesh.ARRAY_VERTEX]
	var normal=mesh[Mesh.ARRAY_NORMAL]
	var tangent=mesh[Mesh.ARRAY_TANGENT]
	var ind=mesh[Mesh.ARRAY_INDEX]
	for loop in loops:
		var center=loop[1]
		if absf(center.x)<.213:continue
		var axis=center.direction_to(point("lowerarm_l" if center.x>0. else "lowerarm_r"))
		var rim={}
		for i in loop[0]:rim[pts[i]]=true
		var beside={}
		for i in range(0,ind.size(),3):
			for j in 3:
				if not pts[ind[i+j]] in rim:continue
				beside[pts[ind[i+(j+1)%3]]]=true
				beside[pts[ind[i+(j+2)%3]]]=true
				break
		var radius=.044 if narrow else .053
		for i in pts.size():
			var p=pts[i]
			if not p in beside:continue
			var delta=p-center
			var outer=p in rim
			var radial=delta.slide(axis)
			var dir=radial.normalized()
			var len_=lerpf(radial.length()+(.005 if outer else .0011),radius,.42 if outer else .25)
			var along=delta.dot(axis)*.38+(.009 if outer else -.006)
			pts[i]=center+dir*len_+axis*along
			var n=dir.slerp(normal[i],.057 if outer else .38).normalized()
			normal[i]=n
			var t=Vector3(tangent[4*i],tangent[4*i+1],tangent[4*i+2]).slide(n).normalized()
			for j in 3:tangent[4*i+j]=t[j]
	mesh[Mesh.ARRAY_VERTEX]=pts
	mesh[Mesh.ARRAY_NORMAL]=normal
	mesh[Mesh.ARRAY_TANGENT]=tangent

func sew(a,b):
	var links=mesh[Mesh.ARRAY_INDEX]
	# Zip two old edges to each new edge once at the upper arm.
	# From there the elbow and cuff only need twenty sides.
	if a.size()==2*b.size():
		for j in b.size():
			var k=j*2
			links.append_array(PackedInt32Array([a[k],a[k-1],b[j],a[k-1],b[j-1],b[j],a[k-1],a[k-2],b[j-1]]))
	else:
		assert(a.size()==b.size())
		for j in a.size():
			links.append_array(PackedInt32Array([a[j],a[j-1],b[j-1],b[j-1],b[j],a[j]]))
	mesh[Mesh.ARRAY_INDEX]=links

func neckline(rim):
	var previous=rim
	var points=mesh[Mesh.ARRAY_VERTEX]
	var pose=mesh[Mesh.ARRAY_BONES]
	var force=mesh[Mesh.ARRAY_WEIGHTS]
	var rise=[.0,.036,.039,.011,.026][style]
	var turn=[.0,.021,.006,.003,.009][style]
	for line in [[.18,.09],[.85,.29],[1.,.24],[1.02,.04],[.92,-.174],[.0,-.183]]:
		var ring=[]
		for i in rim:
			var p=points[i]
			var d=Vector3(p.x,.0,p.z+.087).normalized()
			var lap=smoothstep(-.094,-.023,p.z)
			var h=rise*(1.-lap*(.92 if style==1 else .31))
			p.y+=line[0]*h
			p+=d*(line[0]*turn*(1.-lap*.637)+line[1]*.018)
			var n=Vector3.UP if line[0]>=1. else d if line[1]>.0 else -d
			var k=i*4
			ring.append(add(p,n,force.slice(k,k+4),pose.slice(k,k+4),Vector2(p.x*1.1+.512,p.y*.37),.911))
		sew(previous,ring)
		previous=ring

func sleeve(rim,x):
	var socket="_l" if x>0. else "_r"
	var elbow=point("lowerarm"+socket)
	var wrist=point("hand"+socket)
	var upper=joint.joints["upperarm"+socket]
	var upper_t=joint.joints["upperarm_twist_01"+socket]
	var lower=joint.joints["lowerarm"+socket]
	var lower_t=joint.joints["lowerarm_twist_01"+socket]
	var hand=joint.joints["hand"+socket]
	var pts=mesh[Mesh.ARRAY_VERTEX]
	var start=Vector3.ZERO
	for i in rim:start+=pts[i]
	start/=rim.size()
	var run=(elbow-start).normalized()
	var fore=(wrist-elbow).normalized()
	var h1=start.distance_to(elbow)
	var h2=elbow.distance_to(wrist)
	var previous=rim
	var warm=[.0,.009,.008,-.002,.014][style]
	# Signed fractional length, radius in millimetres. A thin return
	# avoids daylight between the cuff and the relaxed or gripping hand.
	for info in [[-.84,50.],[-.51,50.],[-.26,49.],[-.07,47.],[.033,47.],[.121,46.],[.21,48.],[.343,46.],[.53,42.],[.628,39.],[.745,35.],[.818,34.],[.831,30.],[.92,30.],[.937,28.],[.934,22.]]:
		var r=info[0]
		var bend=smoothstep(-.58,.31,r)
		var wrist_fit=smoothstep(.68,.931,r)
		var axis=run.slerp(fore,bend).normalized()
		var pivot=elbow+run*h1*minf(.0,r)+fore*h2*maxf(.0,r)
		var rot=Quaternion(run,axis)
		var radius=info[1]*.001*(.91 if narrow else 1.)+warm*lerpf(1.,.43,wrist_fit)
		var twist=smoothstep(.112,.793,r)*.37
		var handed=wrist_fit*.234
		var joints=PackedInt32Array([upper,upper_t,lower,lower_t] if r<.58 else [lower,lower_t,hand,0])
		var weights=PackedFloat32Array([(1.-bend)*.63,(1.-bend)*.37,bend*(1.-twist),bend*twist] if r<.58 else [(1.-handed)*(1.-twist),twist*(1.-handed),handed,0.])
		var ring=[]
		for step in range(0,rim.size(),2):
			var i=rim[step]
			var offset=(pts[i]-start).slide(run)
			var dir=(rot*offset).normalized()
			var angle=atan2(dir.z,dir.y)
			var crease=sin(37.*r+2.3*angle)+.46*sin(r*65.-angle)
			var roll=crease*(.001 if style==3 else .0025)*(1.-wrist_fit)
			var p=pivot+dir*(lerpf(offset.length(),radius,smoothstep(-1.,-.366,r))+roll)
			var n=(dir+axis*(.11*crease+.067)).normalized()
			var st=Vector2(.43+angle*.09,.515+.113*r)
			ring.append(add(p,n,weights,joints,st,1.))
		sew(previous,ring)
		previous=ring
