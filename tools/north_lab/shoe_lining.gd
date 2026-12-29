extends RefCounted
# Finish the open lining on all four lasts per style. New cords use
# the tongue's own UV landmarks, so the men's and women's shape,
# seams, lengths and mirrored hand-built lasts remain independent.
const HEEL=[673,694,691,690,689,715,714,717,701,700,699,703,685,684,681,680,679,710,707,706,666,665,664,674]
# Pairs of existing eyelet centres on each of the two 768px patterns.
const BOOT=[[326,419,433,426],[329,442,432,449],[343,469,417,479],[352,493,414,503],[350,522,405,538],[347,559,400,553]]
const RUNNER=[[304,446,450,451],[312,485,442,480],[320,525,431,524],[335,568,414,567]]
var work
var points
var normals
var uv
var elements
var geom
var lookup={}

# Points found in UV space are fixed to the underlying upper rather
# than spaced uniformly in the air above it.
func on_last(pixel):
	var q=pixel/768.
	var cache=lookup.get(pixel)
	if cache==null:
		for h in range(0,elements.size(),3):
			var a=elements[h]
			var b=elements[h+1]
			var c=elements[h+2]
			var da=uv[b]-uv[a]
			var db=uv[c]-uv[a]
			var delta=q-uv[a]
			var det=da.cross(db)
			if absf(det)<1.e-10:continue
			var t=delta.cross(db)/det
			var u=da.cross(delta)/det
			if t<-.00002 or u<-.00002 or t+u>1.00002:continue
			lookup[pixel]=[a,b,c,1.-t-u,t,u]
			cache=lookup[pixel]
			break
	assert(cache!=null)
	var point=Vector3.ZERO
	var normal=Vector3.ZERO
	for i in 3:
		point+=points[cache[i]]*cache[i+3]
		normal+=normals[cache[i]]*cache[i+3]
	return [point,normal.normalized()]

func sample(p,n,st=Vector2(.855,.924),dye=Color.WHITE):
	return [p,n,st,dye]

func put(q):
	geom.set_normal(q[1])
	geom.set_uv(q[2])
	geom.set_color(q[3])
	geom.add_vertex(q[0])

func tri(a,b,c):
	put(a);put(b);put(c)

func enclose(rim,next):
	for j in rim.size():
		tri(rim[j],rim[j-1],next[j-1])
		tri(rim[j],next[j-1],next[j])

func line_inside(right):
	var ids=HEEL.duplicate()
	if right:ids.reverse()
	var center=Vector3.ZERO
	for id in ids:center+=points[id]
	center/=float(ids.size())
	var ring=[]
	var wall=[]
	var bed=[]
	var floor_=Vector3(center.x,.030 if work else .023,center.z)
	var hue=Color("423833") if work else Color("5b5954")
	# The seam following the gusset, the padded footbed and the
	# return into the heel are part of the same closed surface.
	for id in ids:
		var delta=points[id]-center
		delta.y=.0
		var inward=-delta.normalized()
		var low=floor_+delta*.904
		var turn=floor_+delta*.809+Vector3.UP*.0011
		var coord=Vector2(.498,.456)+Vector2(delta.x,delta.z)*.34
		var seam=Vector2(.491,.414)+Vector2(delta.x,delta.z)*.39
		ring.append(sample(points[id],inward,seam,Color("e0d7c8")))
		wall.append(sample(low,(inward+.23*Vector3.UP).normalized(),coord,Color("726251")))
		bed.append(sample(turn,Vector3.UP,Vector2(.875,.924)+Vector2(delta.x,delta.z)*.824,hue))
	enclose(ring,wall)
	enclose(wall,bed)
	var sole=sample(floor_,Vector3.UP,Vector2(.875,.924),hue.lightened(.117))
	for i in bed.size():tri(bed[i],bed[i-1],sole)

func cap(row,position,n,reverse,tint):
	var apex=sample(position,n,Vector2(.878,.921),tint)
	for j in row.size():
		if reverse:tri(row[j-1],row[j],apex)
		else:tri(row[j],row[j-1],apex)

func braid(anchors):
	var ring=[]
	var hue=Color("756452") if work else Color("e5e1da")
	for j in anchors.size():
		var center=anchors[j][0]
		var along=(anchors[mini(j+1,anchors.size()-1)][0]-anchors[maxi(j-1,0)][0]).normalized()
		var up=anchors[j][1].slide(along).normalized()
		var span=up.cross(along)
		var row=[]
		for i in 6:
			var a=float(i)*TAU/6.
			var normal=sin(a)*up+cos(a)*span
			var point=center+sin(a)*up*.00167+cos(a)*span*(.00392 if work else .00436)
			var coord=(Vector2(.819,.921) if work else Vector2(.401,.541))+Vector2(j*.018,.017*cos(a)+.007*sin(a))
			row.append(sample(point,normal,coord,hue))
		if j==0:cap(row,center,-along,true,hue)
		else:enclose(ring,row)
		if j==anchors.size()-1:cap(row,center,along,false,hue)
		ring=row

func eyelet(base):
	var axis=base[1]
	var pos=base[0]
	var u=axis.cross(Vector3.RIGHT).normalized()
	var v=axis.cross(u)
	var tone=Color("dfccae")
	var ring=[]
	for j in 3:
		var row=[]
		var r=[.00572,.00541,.00271][j]
		var h=[-.00131,.00108,.00148][j]
		for k in 8:
			var side=u*cos(k*PI*.25)+v*sin(k*PI*.25)
			var st=Vector2(.839,.914)+Vector2(side.x,side.y)*.023
			var normal=(axis+side*[1.21,.31,-.19][j]).normalized()
			row.append(sample(pos+axis*h+side*r,normal,st,tone if j else Color("766658")))
		if j==0:cap(row,pos-axis*.00131,-axis,true,tone)
		else:enclose(ring,row)
		if j==2:cap(row,pos+axis*.00007,axis,false,Color("422d27"))
		ring=row

func close_pair(a,b):
	var nodes=[]
	for k in 5:
		var t=k*.25
		var anchor=on_last(a.lerp(b,t))
		var clearance=.00031+sin(PI*t)*.00286
		anchor[0]+=anchor[1]*clearance
		nodes.append(anchor)
	braid(nodes)

func finish(arr,boot,right):
	work=boot
	points=arr[Mesh.ARRAY_VERTEX]
	normals=arr[Mesh.ARRAY_NORMAL]
	uv=arr[Mesh.ARRAY_TEX_UV]
	elements=arr[Mesh.ARRAY_INDEX]
	geom=SurfaceTool.new()
	geom.begin(Mesh.PRIMITIVE_TRIANGLES)
	line_inside(right)
	var pairs=BOOT if work else RUNNER
	for row in pairs:
		var start=Vector2(row[0],row[1])
		var end=Vector2(row[2],row[3])
		if work:
			eyelet(on_last(start))
			eyelet(on_last(end))
		close_pair(start,end)
	geom.index()
	geom.generate_tangents()
	var added=geom.commit_to_arrays()
	var shade=PackedColorArray()
	for j in points.size():
		var y=points[j].y
		var deep=1.-smoothstep(.009,.036,y)
		var tint=Color("f0eeeb") if work else Color("ede9e0")
		var rim=smoothstep(.082,.14,y)
		var tone=tint.darkened(deep*(.117 if work else .202)+rim*.043)
		shade.append(tone)
	arr[Mesh.ARRAY_COLOR]=shade
	var idx=added[Mesh.ARRAY_INDEX]
	for j in idx.size():idx[j]+=points.size()
	added[Mesh.ARRAY_INDEX]=idx
	for k in Mesh.ARRAY_MAX:
		if added[k]==null:continue
		assert(arr[k]!=null)
		arr[k].append_array(added[k])
	return arr
