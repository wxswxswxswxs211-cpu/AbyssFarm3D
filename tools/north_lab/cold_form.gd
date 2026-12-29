extends "res://hangar_mesh.gd"
# Shared modelling primitives for the casework. Edge normals roll into the
# flats but remain discontinuous across a seam between two moving pieces.
var edge_value=0.
var project=-1

func smooth_panel(a,b,c,d,ma,mb,mc,md,col,cell):
	var ink=Color(col)
	var axis=ma+mb+mc+md
	project=(stamp.basis*axis).abs().max_axis_index()
	if (b-a).cross(c-a).dot(axis)>0.:
		corner(a,ma,O3,ink,cell);corner(c,mc,O3,ink,cell);corner(b,mb,O3,ink,cell)
		corner(a,ma,O3,ink,cell);corner(d,md,O3,ink,cell);corner(c,mc,O3,ink,cell)
	else:
		corner(a,ma,O3,ink,cell);corner(b,mb,O3,ink,cell);corner(c,mc,O3,ink,cell)
		corner(a,ma,O3,ink,cell);corner(c,mc,O3,ink,cell);corner(d,md,O3,ink,cell)
	project=-1

const O3=Vector2.ZERO
const U3=Vector2.RIGHT
const V3=Vector2.DOWN
func shaft(a,b,r,ink,cell=METAL,n=8,top=-1.):
	var h=a.distance_to(b)
	if h<.001:return
	var axis=(b-a)/h
	var spin=Basis(Quaternion(Y,axis))
	var r1=top if top>=.01 else r
	var slope=axis*((r-r1)/h)
	var count=maxi(n,16 if r>=10. else 12 if r>5. else 8)
	var last=spin.x
	for j in range(1,count+1):
		var at=spin*X.rotated(Y,j*TAU/count)
		var m=(last+slope).normalized()
		var p=(at+slope).normalized()
		facet(a+last*r,a+at*r,a,O3,U3,V3,-axis,Color(ink),cell)
		smooth_panel(a+last*r,a+at*r,b+at*r1,b+last*r1,m,p,p,m,ink,cell)
		facet(b+last*r1,b+at*r1,b,O3,U3,V3,axis,Color(ink),cell)
		last=at

# Open turned profile. The last ring can be recessed into the shell.
func turned(origin,axis,rows,segments=20):
	var spin=Basis(Quaternion(Y,axis))
	var edge=edge_value
	var prev=[]
	for row in rows:
		var p=origin+axis*row[0]
		var r=row[1]
		if prev:
			var q=origin+axis*prev[0]
			var delta=row[0]-prev[0]
			var slope=(prev[1]-r)
			edge_value=row[3] if row.size()>3 else .0
			var u=spin.x
			for j in range(1,segments+1):
				var v=spin*X.rotated(Y,j*TAU/segments)
				var t=(u*delta+axis*slope).normalized()
				var w=(v*delta+axis*slope).normalized()
				if prev[1]<=.0:
					facet(q,p+v*r,p+u*r,O3,U3,V3,-axis,Color(row[2]),METAL)
				elif r<=.0:
					facet(q+u*prev[1],q+v*prev[1],p,O3,U3,V3,axis,Color(row[2]),METAL)
				else:
					smooth_panel(q+u*prev[1],q+v*prev[1],p+v*r,p+u*r,t,w,w,t,row[2],METAL)
				u=v
		prev=row
	edge_value=edge

func crown(end,r,hole,col,rim,depth=7.):
	turned(end,Y,[[-depth,r*.96],[-1.05,r,col],[.0,r*.912,rim,.127],
		[.0,hole*1.18,col],[-.275,hole*1.08,rim,.08],[-.48,hole,"3c4041"],
		[-depth*.48,hole*.98,"151619"],[-depth,hole*.93,"090b0d"],[-depth,0.,"070808"]],24 if r>9. else 16)

# A rounded lozenge with an adjustable crown. The rear of a stock and
# both sides of a grip can have different rakes, heel flares and tapers.
func palm(rows,tint,material,exponent=.59,segments=16):
	var last=[]
	var old_centre
	var edge=edge_value
	var base_normal=[]
	for k in rows.size():
		var row=rows[k]
		var centre=Vector3(0.,(row[1]+row[2])*.5,row[0])
		var front=(row[2]-row[1])*.5
		var width=row[3]*.5
		var ring=[]
		var normals=[]
		for j in segments:
			var angle=TAU*j/segments
			var u=cos(angle)
			var v=sin(angle)
			var x=signf(u)*pow(absf(u),exponent)
			var y=signf(v)*pow(absf(v),exponent)
			ring.append(centre+Vector3(x*width,y*front,0.))
			normals.append(Vector3(signf(u)*pow(absf(u),2.-exponent)/width,signf(v)*pow(absf(v),2.-exponent)/front,0.).normalized())
		for j in segments:
			if k!=0:
				var axis=(ring[j]-last[j]).normalized()
				var before=(ring[j-1]-last[j-1]).normalized()
				var a=base_normal[j-1].slide(before).normalized()
				var b=base_normal[j].slide(axis).normalized()
				var c=normals[j].slide(axis).normalized()
				var d=normals[j-1].slide(before).normalized()
				var dye=row[4] if row.size()>4 else tint
				var finish=row[5] if row.size()>5 else material
				edge_value=.19 if absf(row[0]-old_centre.z)<1.94 else edge
				smooth_panel(last[j-1],last[j],ring[j],ring[j-1],a,b,c,d,dye,finish)
				edge_value=edge
			if not k or k==rows.size()-1:
				facet(ring[j-1],ring[j],centre,O3,U3,V3,-Z if not k else Z,Color(tint),material)
		last=ring
		base_normal=normals
		old_centre=centre
	edge_value=edge

# Longitudinal forging. Each row gives left half of a custom crown with
# flat flanks and curved haunches, in front-to-back local coordinates.
func wrought(rows,col,cell=METAL,blend=.245,cap_end=true):
	var last=[]
	var edge=edge_value
	for i in rows.size():
		var row=rows[i]
		var ring=[]
		var pivot=Vector3.ZERO
		for knot in row[1]:
			ring.append(Vector3(knot[0],row[0],knot[1]))
		for j in range(ring.size()-1,-1,-1):
			var u=ring[j]
			if absf(u.x)>.001:ring.append(Vector3(-u.x,u.y,u.z))
		for p in ring:pivot+=p
		pivot/=ring.size()
		var count=ring.size()
		for j in count:
			var a=ring[j-1]
			var b=ring[j]
			if not i or (i==rows.size()-1 and cap_end):
				facet(a,b,pivot,O3,U3,V3,Y if i else -Y,Color(col),cell)
			if not i:continue
			var c=last[j]
			var d=last[j-1]
			var out=((a+b)*.5-pivot).normalized()
			var n=(a-b).cross(d-b).normalized()
			if n.dot(out)<.0:n=-n
			var n0=(ring[j-2]-a).cross(d-a).normalized()
			var n1=(b-ring[(j+1)%count]).cross(c-b).normalized()
			if n0.dot(a-pivot)<.0:n0=-n0
			if n1.dot(b-pivot)<.0:n1=-n1
			var soft=clampf(blend*4.52/a.distance_to(b),.017,.41)
			var m0=n.lerp(n0,soft).normalized()
			var m1=n.lerp(n1,soft).normalized()
			edge_value=edge+(.23 if absf(a.y-d.y)<1.18 else .15 if a.distance_to(b)<2.16 else 0.)
			smooth_panel(a,b,c,d,m0,m1,m1,m0,row[2] if row.size()>2 else col,cell)
		last=ring
		edge_value=edge

func gripper(y,z,amount,side,x,stride,tilt,tone,bright,dark,length_=16.):
	var saved=edge_value
	for i in amount:
		var c=Vector3(x*side,y+i*stride,z)
		var along=Z.rotated(X,tilt)*length_*.5
		var across=Y.rotated(X,tilt)*stride
		var a=c-across*.41
		var b=c-across*.18+X*side*.73
		var e=c+across*.15+X*side*.72
		var f=c+across*.43
		edge_value=.06
		quad(a-along,a+along,b+along,b-along,X*side-across,dark,METAL)
		edge_value=.16
		quad(b-along,b+along,e+along,e-along,X*side,tone,METAL)
		edge_value=.09
		quad(e-along,e+along,f+along,f-along,X*side+across,bright,METAL)
		for v in [-along,along]:
			quad(a+v,b+v,e+v,f+v,v,tone,METAL)
	edge_value=saved

# A real opening through the end face. Join an arbitrary convex forging
# to an inscribed collar in angular order to avoid a dark painted disk.
func hollow_face(half,end_y,level,hole,col):
	var at=Vector3(0,end_y,level)
	var loop=[]
	for v in half:loop.append(Vector3(v[0],end_y,v[1]))
	for i in range(loop.size()-1,-1,-1):
		if loop[i].x>.0001:loop.append(Vector3(-loop[i].x,end_y,loop[i].z))
	for k in loop.size():
		var a=loop[k-1]
		var b=loop[k]
		var n=(a-at).normalized()
		var p=(b-at).normalized()
		var splits=maxi(1,ceili(n.angle_to(p)/.29))
		for i in splits:
			var t=float(i)/splits
			var u=float(i+1)/splits
			quad(a.lerp(b,t),a.lerp(b,u),at+n.slerp(p,u)*hole,at+n.slerp(p,t)*hole,Y,col,METAL)

func coin(at,axis,r,tone,gasket,cut=.0):
	turned(at,axis,[[-.83,r+.42],[-.24,r+.42,gasket],[.12,r+.16,gasket],
		[.37,r-.11,tone,.14],[.41,r*.74,tone],[.41,0.,tone]],12)
	if cut!=0.:
		var spin=Basis(Quaternion(Y,axis))*Basis(Y,cut)
		block(at+axis*.452,Vector3(r*1.37,.091,maxf(.28,r*.21)),VOID,METAL,spin)

func inlay(points,width,tint,material=METAL):
	for j in range(1,points.size()):
		var a=points[j-1]
		var b=points[j]
		var half=(b-a).cross(X).normalized()*(width*.5)
		var n=X*signf(a.x)
		quad(a-half,a+half,b+half,b-half,n,tint,material)
