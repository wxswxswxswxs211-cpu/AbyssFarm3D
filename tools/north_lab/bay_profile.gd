extends "res://service_profile.gd"
# Common construction for the depot equipment. Coordinates in mm. +Z
# faces the aisle, +Y up. Station layout and collision remain in metres.
const FOREST="365b58"
const SEA="486d6b"
const REPAINT="704034"
const BAKED="a34d38"
const RED_LEAD="7c392c"
const BLACK="252c2d"
const HOSE="303130"
const BAND_PAINT="dcb15e"
const CHAIN="686355"
const ENAMEL="e5dbc1"
const SEAT="555d59"
const PLANED="a08059"
const PLASTER="b0a793"
const VENTED=11
const MAT=12
const WAGON=13
const CLOTH=14
const LIGHT=15
const PANEL=3
const HAZARD=4
const MARKS=[
	[0,0,512,232],
	[512,0,512,232],
	[1024,0,512,232],
	[1536,0,512,272],
	[0,248,1536,184],
	[0,444,1536,184],
	[0,640,1536,184],
	[1536,280,512,192],
	[1536,488,512,336],
	[0,832,744,504],
	[752,832,376,504],
	[1136,832,464,504],
	[1608,832,440,504],
	[1564,1348,476,118],
	[1088,1348,476,118],
	[612,1348,476,118],
	[136,1348,476,118],
	[1564,1476,476,118],
	[1088,1476,476,118],
	[612,1476,476,118],
	[136,1476,476,118],
	[0,1612,504,224],
	[512,1612,504,224],
	[1024,1612,504,224],
	[1536,1612,504,224],
	[0,1848,504,200],
	[512,1848,504,200],
	[1024,1848,504,200],
	[1536,1848,504,200]
]

func factory(z):
	if not z.materials.has_meta(&"factory_coat"):
		var coat=ShaderMaterial.new()
		coat.shader=preload("res://workshop.gdshader")
		coat.resource_name="DepotEnamel"
		coat.set_shader_parameter("field",z.materials.image("armature_oil"))
		coat.set_shader_parameter("honing",z.materials.image("armature_lap"))
		coat.set_shader_parameter("dies",z.materials.image("workshop_marks"))
		z.materials.set_meta(&"factory_coat",coat)
	pigment=z.materials.get_meta(&"factory_coat")
	cloth=StandardMaterial3D.new()

func tag(p,w,h,index,axis=ID.basis,base=GREY,depth=2.):
	var r=MARKS[index]
	var src=Rect2((r[0]+6.)/2048.,(r[1]+6.)/2048.,(r[2]-12.)/2048.,(r[3]-12.)/2048.)
	press_plate(p,axis.x*w,-axis.y*h,src,base,depth)

func plate(p,w,h,index,base=GREY):
	block(p,Vector3(w+12.,h+12.,6.),base,METAL)
	tag(p+Z*5.,w,h,index,ID.basis,base,3.)
	for x in [-1.,1.]:
		for y in [-1.,1.]:
			pin(p+Vector3((w*.5-8.)*x,(h*.5-8.)*y,4.),Z,3.7,2.8,BRUSH,METAL)

func pad(p,d,col=FOREST,cell=PAINT,edge=4.):
	horizontal(p,d,edge*2.36,col,cell,edge,1)

func strap(a,b,w,t,col=GREY,layer=METAL):
	var delta=b-a
	block((a+b)*.5,Vector3(delta.length(),w,t),col,layer,Basis(Quaternion(X,delta.normalized())))

func angle_post(p,h,w,leg,s,t,col=FOREST,layer=PAINT):
	block(p+X*s*(w-leg)*.5,Vector3(leg,h,w),col,layer)
	block(p+Z*t*(w-leg)*.5,Vector3(w,h,leg),col,layer)

func tray(p,dim,col,hue=PAINT):
	# Folded tray, open at the top. The bottom is just one layer.
	var w=dim.x*.5
	var d=dim.z*.5
	var t=minf(6.,dim.y*.243)
	block(p+Y*t*.5,Vector3(dim.x,t,dim.z),col,hue)
	for s in [-1.,1.]:
		block(p+Vector3(0,dim.y*.5,s*(d-t*.5)),Vector3(dim.x,dim.y,t),col,hue)
		block(p+Vector3(s*(w-t*.5),dim.y*.5,0),Vector3(t,dim.y,dim.z-2.*t),col,hue)

func timbers(p,dim,boards,base=0):
	var tones=[PLANED,"986f50","927052","997551","967353","a5825e","947459"]
	var pitch=dim.z/boards
	for i in boards:
		var center=p+Z*((i+.5)*pitch-dim.z*.5)
		var hue=tones[(i+base)%tones.size()]
		block(center,Vector3(dim.x,dim.y,pitch-1.7),hue,GRAIN)
		if i in [0,boards-1]:
			for s in [-1.,1.]:
				pin(center+Vector3(s*(dim.x*.5-52.),dim.y*.5-.9,0.),Y,6.,1.29,SEAT,METAL,8)
	for s in [-1.,1.]:
		var end=p+X*s*(dim.x*.5)
		block(end+X*s*2.,Vector3(5.,dim.y+1.,dim.z+5.),SEAT,METAL)
		for t in [-1.,1.]:
			block(end+X*(-18.*s)+Z*t*dim.z*.5,Vector3(44.,dim.y,5.),GREY,METAL)
			pin(end+X*(-18.*s)+Z*t*dim.z*.5,Z*t,6.5,5.,BRUSH,METAL)
	block(p+Z*dim.z*.5-Y*(dim.y*.5-8.),Vector3(dim.x-81.,16.,4.),"755337",SAWN)

func notice(p,w,axis=ID.basis):
	var h=w*1.34
	var prev=stamp
	stamp*=Transform3D(axis,p)
	block(O,Vector3(w+28.,h+39.,8.),"82664c",SAWN)
	tag(Z*6.,w,h,10)
	block(Vector3(0.,h*.5+2.,8.),Vector3(w*.52,21.,7.),BRUSH,METAL)
	pin(Vector3(0.,h*.5+12.,7.),Z,6.,4.,DARK,METAL)
	stamp=prev

func tin(p,r,h,col,which=26):
	roll(p,Y,[[0.,0.],[0.,r-4.,GREY],[5.,r,BRUSH],[14.,r,BRUSH],[16.,r-3.,SEAT],[h-15.,r-3.,col,PAINT],[h-11.,r,BRUSH],[h-3.,r,BRUSH],[h,r-4.,GREY],[h-3.,r-7.,SEAT],[h-3.,0.,col,PAINT]],12)
	tag(p+Vector3(0.,h*.54,r-2.),r*1.3,r*.52,which,ID.basis,GREY,r*.33)
	pin(p+Vector3(0.,h-3.,-r*.54),Y,r*.163,9.,RED_LEAD,PAINT,8)
