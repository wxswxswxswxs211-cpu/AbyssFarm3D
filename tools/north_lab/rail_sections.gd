extends RefCounted
# One bay, in metres. The mesh runs along local X, with a joint at
# x = +/- .32. A shared tangent at every joint keeps both rails continuous.
enum Part { BALLAST, SLEEPER, WING, CROWN, IRON, NUT, BOARD, CHIP }
enum Bay { NORMAL, DECK, SIDING, POINTS }
const STEP=.64
const GAUGE=.76
const CONTACT=.0955
const X=Vector3.RIGHT
const Z=Vector3.BACK
const Y=Vector3.UP
const ALL=4
var vertices=PackedVector3Array()
var normals=PackedVector3Array()
var tags=PackedVector2Array()
var indices=[PackedInt32Array(),PackedInt32Array(),PackedInt32Array(),PackedInt32Array()]

func triangle(a,b,c,id,levels=1,number=0.):
	var i=vertices.size()
	var normal=(c-a).cross(b-a).normalized()
	for q in [a,b,c]:
		vertices.append(q)
		normals.append(normal)
		tags.append(Vector2(id,number))
	for j in levels:indices[j].append_array(PackedInt32Array([i,i+1,i+2]))

# Godot's front face is clockwise. Keep the bevels sharp even in
# shadow; the normal is constant on a machined face.
func quad(a,b,c,d,id,levels=1,number=0.):
	var i=vertices.size()
	var normal=(d-a).cross(b-a).normalized()
	for q in [a,b,c,d]:
		vertices.append(q)
		normals.append(normal)
		tags.append(Vector2(id,number))
	for j in levels:indices[j].append_array(PackedInt32Array([i,i+1,i+2,i,i+2,i+3]))

func beam(at:Vector3,size:Vector3,id,detail=1,top=1):
	var x=X*size.x*.5;var z=Z*size.z*.5;var y=Y*size.y*.5
	var a=at-x-z+y;var b=at+x-z+y
	var c=at+x+z+y;var d=at-x+z+y
	quad(a,b,c,d,id,top)
	for pair in [[a,d],[d,c],[c,b],[b,a]]:
		var f=pair[0];var h=pair[1]
		quad(f,h,h-y*2.,f-y*2.,id,detail)

func run(a:Vector2,b:Vector2,tag,levels):
	var p=Vector3(-STEP*.5,a.y,a.x)
	var q=Vector3(-STEP*.5,b.y,b.x)
	quad(p,p+X*STEP,q+X*STEP,q,tag,levels)

func rail(z:float):
	# A foot on the plate, recessed web, and a bright upper running band.
	# Only the top band survives in the smallest projected section.
	for side in [-1.,1.]:
		var chain=[Vector2(.066,.0475),Vector2(.066,.054),Vector2(.011,.060),
			Vector2(.011,.073),Vector2(.035,.078),Vector2(.035,.089),Vector2(.028,CONTACT)]
		for i in range(1,chain.size()):
			var a=chain[i-1]*Vector2(side,1.)+Vector2(z,0.)
			var b=chain[i]*Vector2(side,1.)+Vector2(z,0.)
			var lod=3 if i==6 else 2 if i==2 or i==3 or i==5 else 1
			run(a if side<0. else b,b if side<0. else a,Part.CROWN if i==6 else Part.WING,lod)
	run(Vector2(z-.028,CONTACT),Vector2(z+.028,CONTACT),Part.CROWN,ALL)

func fixing(z:float):
	beam(Vector3(0.,.041,z),Vector3(.195,.013,.355),Part.IRON,2,2)
	for side in [-1.,1.]:
		var dir=Z*side
		var a=Z*z+Y*.0476
		# The toe of the clip bears on the rail foot. The bolt secures
		# the outer part of the clip to the cast plate.
		var heel=a+dir*.108
		beam(heel+Y*.005,Vector3(.079,.011,.078),Part.WING,1,2)
		var t=a+dir*.043+Y*.014
		var m=a+dir*.078+Y*.021
		var q=heel+Y*.011
		var w=X*(side*.032)
		for pair in [[t,m],[m,q]]:
			var f=pair[0];var h=pair[1]
			quad(f-w,f+w,h+w,h-w,Part.IRON,2)
			quad(f-w,h-w,h-w-Y*.007,f-w-Y*.007,Part.WING)
			quad(f+w,f+w-Y*.007,h+w-Y*.007,h+w,Part.WING)
		var start=q+Y*.021
		for j in 6:
			var v=Z.rotated(Y,TAU*j/6.)*.022
			var u=Z.rotated(Y,TAU*(j+1)/6.)*.022
			triangle(start,start+u,start+v,Part.NUT)
			quad(start+v,start+u,start+u-Y*.021,start+v-Y*.021,Part.IRON)

func lumber():
	# Trapezoidal silhouette with a narrow exposed arris on either side.
	var a=Vector3(-.103,.0345,-1.34)
	var b=Vector3(.103,.0345,-1.34)
	var d=Z*2.68
	quad(a,b,b+d,a+d,Part.SLEEPER,ALL)
	for s in [-1.,1.]:
		var e=Vector3(.103*s,.0345,-1.34*s)
		var f=e+Vector3(.012*s,-.009,0.)
		var h=f-Y*.038
		quad(e,f,f+d*s,e+d*s,Part.SLEEPER,3)
		quad(f,h,h+d*s,f+d*s,Part.SLEEPER,2)
		var v=Z*1.34*s
		var k=X*.114*s
		quad(v-k-Y*.01,v-k+Y*.033,v+k+Y*.033,v+k-Y*.01,Part.SLEEPER,2)

func crossing():
	# Separate longitudinal boards, including a gap at each wheel flange.
	for side in [-1.,1.]:
		for j in 4:
			var z=side*(.917+j*.242)
			beam(Vector3(0.,.04,z),Vector3(.633,.076,.234),Part.BOARD,2,ALL)
			if j==0 or j==3:beam(Vector3(.185*side,.081,z),Vector3(.048,.008,.048),Part.IRON)
	for j in range(-2,3):
		beam(Vector3(0.,.04,j*.259),Vector3(.633,.076,.252),Part.BOARD,2,ALL)
		if j:beam(Vector3(.186*signi(j),.081,j*.259),Vector3(.044,.008,.044),Part.IRON)

func ballast():
	# Below the outside toe the ballast runs into the terrain. The shader
	# varies this edge at world positions shared by adjacent bays.
	run(Vector2(-2.22,-.031),Vector2(-1.442,.024),Part.BALLAST,ALL)
	run(Vector2(-1.442,.024),Vector2(-.362,.015),Part.BALLAST,ALL)
	run(Vector2(-.362,.015),Vector2(.362,.015),Part.BALLAST,ALL)
	run(Vector2(.362,.015),Vector2(1.442,.024),Part.BALLAST,ALL)
	run(Vector2(1.442,.024),Vector2(2.22,-.031),Part.BALLAST,ALL)

func chip(center:Vector3,i:int,scale_:float):
	var tip=center+Vector3(.008,.029,.011)*scale_
	var base=center-Y*.013
	for j in 5:
		var p=Z.rotated(Y,TAU*j/5.+2.4*i)*scale_*(.033+.008*sin(2.31*j))
		var q=Z.rotated(Y,TAU*(j+1)/5.+2.4*i)*scale_*(.033+.008*sin(2.31*(j+1)))
		triangle(tip,base+q,base+p,Part.CHIP,1,i+1.)

func build(mode:int)->ArrayMesh:
	if mode!=Bay.POINTS:ballast()
	for side in [-1.,1.]:
		rail(side*GAUGE)
		if mode!=Bay.DECK and mode!=Bay.POINTS:fixing(side*GAUGE)
	if mode==Bay.DECK:crossing()
	elif mode!=Bay.POINTS:
		lumber()
		for i in 18:
			var z=[.12,.38,.58,.99,1.17,1.395,1.521,1.598,1.678][i%9]
			var h=.014+.006*z-maxf(0.,z-1.443)*.071
			chip(Vector3(.191*(1. if i%2 else -1.),h,z*(1. if i<9 else -1.)),i,.83+.38*sin(i*2.61))
	var fields=[]
	fields.resize(Mesh.ARRAY_MAX)
	fields[Mesh.ARRAY_VERTEX]=vertices
	fields[Mesh.ARRAY_NORMAL]=normals
	fields[Mesh.ARRAY_TEX_UV2]=tags
	fields[Mesh.ARRAY_INDEX]=indices[0]
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,fields,[],{.014:indices[1],.049:indices[2],.153:indices[3]})
	mesh.set_meta("faces",indices.map(func(v):return v.size()/3))
	return mesh
