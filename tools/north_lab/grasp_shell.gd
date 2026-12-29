extends RefCounted
# One continuous edge loop at the cuff and one broad, curved pad instead
# of four individually modelled fingers. Retain the source rig's moving
# contact points during the magazine exchange and the opening of the action.
const Face=preload("res://face_parts.gd")
const OVAL=[Vector2(1,0),Vector2(.74,.72),Vector2(0,1),Vector2(-.74,.72),Vector2(-1,0),Vector2(-.74,-.72),Vector2(0,-1),Vector2(.74,-.72)]
const PAD=[Vector2(1,0),Vector2(.82,.82),Vector2(0,1),Vector2(-.82,.82),Vector2(-1,0),Vector2(-.82,-.82),Vector2(0,-1),Vector2(.82,-.82)]
var pose={}
var slots={}
var right={}
var vertices=PackedVector3Array()
var normals=PackedVector3Array()
var colors=PackedColorArray()
var uv=PackedVector2Array()
var joints=PackedInt32Array()
var weights=PackedFloat32Array()
var faces=PackedInt32Array()
var shot=false
var s=1.
var prefix=""
var up=Vector3.UP
var prev=-1

func make(arm,romero,portion):
	shot=romero
	var sk=arm.get_node(arm.skeleton)
	for i in arm.skin.get_bind_count():
		var key=String(arm.skin.get_bind_name(i))
		if key.is_empty():key=String(sk.get_bone_name(arm.skin.get_bind_bone(i)))
		slots[key]=i
		pose[key]=arm.skin.get_bind_pose(i).affine_inverse().origin
		if key.begins_with("Bip01 R ") or key.begins_with("Right"):right[i]=true
	for side in [-1.,1.]:
		s=side
		prefix=("Bip01 R " if s>0. else "Bip01 L ") if shot else ("Right" if s>0. else "Left")
		build(portion)
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=vertices
	a[Mesh.ARRAY_NORMAL]=normals
	a[Mesh.ARRAY_TEX_UV]=uv
	a[Mesh.ARRAY_COLOR]=colors
	a[Mesh.ARRAY_BONES]=joints
	a[Mesh.ARRAY_WEIGHTS]=weights
	a[Mesh.ARRAY_INDEX]=faces
	Face.mark_view(a,romero,pose,right)
	return a

func add(p,n,links,cover,upper):
	var total=0.
	for bond in links:
		total+=bond[1]
		joints.append(slots[bond[0]])
		weights.append(bond[1])
	assert(links.size()<=4 and absf(total-1.)<.0001)
	for k in 4-links.size():
		joints.append(slots[links[0][0]])
		weights.append(0.)
	vertices.append(p)
	normals.append(n)
	colors.append(Color(upper,cover,0.,1.))
	uv.append(Vector2(.5+p.dot(Vector3(.23,.71,.55)),.5+p.dot(Vector3(.69,.14,-.21))))

func tri(a,b,c):
	var cross=(vertices[b]-vertices[a]).cross(vertices[c]-vertices[a])
	var want=normals[a]+normals[b]+normals[c]
	faces.append(a)
	if want.dot(cross)<0.:
		faces.append(b);faces.append(c)
	else:
		faces.append(c);faces.append(b)

func stitch(start,cap=false):
	if prev>=0:
		for i in 8:
			var j=(i+1)%8
			tri(prev+i,prev+j,start+i)
			tri(prev+j,start+j,start+i)
	if cap:
		for i in range(1,7):tri(start,start+i,start+i+1)
	prev=start

func oval(c,f,side,width,depth,links,cover,upper=0.,pad=false):
	var along=side.slide(f).normalized()
	var normal=f.cross(along).normalized()*s
	var start=vertices.size()
	for d in (PAD if pad else OVAL):
		var n=(along*d.x+normal*d.y).normalized()
		add(c+width*d.x*along+depth*d.y*normal,n,links,cover,upper)
	stitch(start)

func key(f,k):
	if shot:
		return prefix+("Thumb1" if f==4 else "Finger"+str(f+1))+["","1","2"][mini(2,k)]
	return prefix+"Hand"+["Index","Middle","Ring","Pinky","Thumb"][f]+str(k+1)

func end(f,k):
	if k==3 and shot:
		var b=pose[key(f,2)]
		return b+pose[key(f,1)].direction_to(b)*(.024 if f==4 else .021)
	return pose[key(f,k)]

func centre(k):
	var mix_=(end(1,k)+end(2,k))*.5
	# The trigger hand keeps the palm clear of the trigger guard.
	return mix_.lerp(end(3,k),.235) if s>0. else mix_.lerp((end(0,k)+end(3,k))*.5,.59)

func build(portion):
	prev=-1
	var arm=prefix+("UpperArm" if shot else "Arm")
	var el=prefix+("ForeTwist" if shot else "ForeArm")
	var hand=prefix+"Hand"
	var w=pose[hand]
	var e=pose[el]
	var along=e.direction_to(w)
	var f=w.direction_to(centre(0))
	var span=end(3,0).direction_to(end(0,0))
	var cuff=along.lerp(f,.36).normalized()
	var bias=Vector3(.006,0,0) if not shot and s>0. else Vector3.ZERO
	up=f.cross(span).normalized()*s
	if portion!=2:
		var a=pose[arm]
		var back=a.direction_to(e)
		var upper_span=span.slide(along).normalized().slide(back).normalized()
		oval(a.lerp(e,.38),back,upper_span,.064,.061,[[arm,1.]],0.,1.)
		oval(a.lerp(e,.87),back,upper_span,.057,.054,[[arm,.73],[el,.27]],0.,.71)
		oval(e,along,span,.054,.052,[[el,.85],[arm,.15]],0.,.46)
		oval(e.lerp(w,.27),along,span,.053,.046,[[el,1.]],0.,.08)
		oval(e.lerp(w,.67),along,span,.043,.037,[[el,.96],[hand,.04]],0.)
		oval(e.lerp(w,.86),along,span,.039,.031,[[el,.76],[hand,.24]],.045)
	oval(w+up*.002,cuff,span,.0385,.030,[[hand,.65],[el,.35]],.26)
	if portion==1:return
	oval(w.lerp(centre(0),.32)+up*.004+bias*.4,f,span,.042,.029,[[hand,1.]],.88)
	oval(w.lerp(centre(0),.68)+up*.005+bias,f,span,.048,.025,[[hand,1.]],1.,0.,true)
	for k in 4:pad_ring(k)
	thumb(w,hand)

func pad_ring(k):
	var d0=centre(k-1) if k else pose[prefix+"Hand"]
	var d1=centre(k)
	var d2=centre(k+1) if k<3 else d1+(d1-d0)
	var f=(d2-d0).normalized()
	var side=end(3,k).direction_to(end(0 if s<0. else 1,k)).slide(f).normalized()
	var top=f.cross(side).normalized()*s
	var extent=[.046,.044,.040,.030][k] if s<0. else [.038,.035,.033,.027][k]
	var depth=[.019,.0145,.013,.008][k]
	var start=vertices.size()
	for d in PAD:
		var edge=maxf(0.,absf(d.x)-.06)
		var inner=1 if d.x>=0. else 2
		var outer=(0 if s<0. else 1) if d.x>=0. else 3
		var p=d1+side*extent*d.x+top*depth*d.y
		if shot and s>0.:p-=top*.002
		if k==0:p+=top*.003
		if k==3:p-=f*.008*absf(d.x)
		var n=(side*d.x+top*d.y+f*(.68 if k==3 else .0)).normalized()
		var next=mini(2,k)
		var before=maxi(0,next-1)
		var base=prefix+"Hand" if k==0 else key(inner,before)
		var bend=.39 if k==0 else .27 if k<3 else .0
		var amount=(.44+edge*.34) if outer!=inner else .0
		var bonds=[[key(inner,next),(1.-amount)*(1.-bend)],[key(outer,next),amount*(1.-bend)],[base,(1.-amount)*bend],[prefix+"Hand" if k==0 else key(outer,before),amount*bend]]
		add(p,n,bonds,1.,0.)
	stitch(start,k==3)

func thumb(w,hand):
	prev=-1
	for k in 4:
		var c=end(4,k)
		var a=w if k==0 else end(4,k-1)
		var b=end(4,k+1) if k<3 else c+(c-a)
		var f=a.direction_to(b)
		var along=f.cross(up).normalized()
		var normal=f.cross(along).normalized()
		if k==0:c=w.lerp(centre(0),.23)+end(3,0).direction_to(end(0,0))*.019-up*.006
		var radius=[.023,.016,.013,.008][k]
		var start=vertices.size()
		for d in OVAL:
			var n=(along*d.x+normal*d.y).normalized()
			var blend=.53 if k==0 else .31 if k<3 else .0
			var bonds=[[key(4,k),1.-blend],[hand if k==0 else key(4,k-1),blend]]
			add(c+n*radius,(n+f*(.76 if k==3 else .0)).normalized(),bonds,1.,0.)
		stitch(start,k in [0,3])
