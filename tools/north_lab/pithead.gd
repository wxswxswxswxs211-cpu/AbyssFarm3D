extends "res://field_mesh.gd"
# Ground dimensions in metres, converted once into FieldMesh's mm atlas.
const H=preload("res://hollow_plan.gd")
const BROWN="75634e"
const IRON="524842"
const OXIDE="844835"
const SOOT="372f29"
const LEAD="585754"
const BLUE="3c565a"
var rng=RandomNumberGenerator.new()
var zone
var lamps=[]
var spans=0
var skips=0
var markers=0

func at(d,x=.0,h=.0):
	return Vector3(H.centre(0,d)+x,H.floor_at(0,d)+h,-d)

func bound(p,size,mat,rot=Basis.IDENTITY):
	var b=zone.collide(node,p,size)
	b.basis=rot
	b.set_meta("surface",mat)
	b.force_update_transform()

func timber(p,size,col=BROWN,rot=Basis.IDENTITY):
	block(p*1000.,size*1000.,col,SAWN,rot)

func sheet(p,size,col=IRON,rot=Basis.IDENTITY):
	block(p*1000.,size*1000.,col,METAL,rot)

func rod(a,b,r,ink=IRON,n=6,last=-1.):
	shaft(a*1000.,b*1000.,r*1000.,ink,METAL,n,last*1000.)

func run(a,b,w,h,col,tile=METAL):
	var d=b-a
	var axis=Basis.looking_at(d.normalized(),Y) if absf(d.normalized().y)<.98 else Basis(Quaternion(-Z,d.normalized()))
	block((a+b)*500.,Vector3(w,h,d.length()+.012)*1000.,col,tile,axis)

func sign_plate(text,point,size,color_,angle=.0):
	var label=Label3D.new()
	preload("res://pixel.gd").sign(label,text,size)
	label.modulate=Color(color_)
	label.visibility_range_end=62.
	label.position=point
	label.rotation.y=angle
	node.add_child(label)
	markers+=1

func rails():
	for j in 99:
		var d=j*.671-8.9
		var base=at(d,.0,.016)+X*rng.randf_range(-.084,.084)
		var width=rng.randf_range(1.47,1.75)
		var angle=rng.randf_range(-.055,.055)
		if j in [6,9,32,84,85,90]:continue
		timber(base,Vector3(width,.067,.156),["6c5b47","594838","74614c","5e5143"][j%4],Basis(Y,angle))
		for s in [-1.,1.]:
			sheet(at(d,s*.445,.059),Vector3(.209,.033,.118),IRON)
	for j in 42:
		var d=j*1.62-9.2
		for s in [-1.,1.]:
			if s>0. and j>39:continue
			var left=at(d,.445*s,.092)
			var right=at(d+1.62,.445*s,.092)
			run(left,right,.052,.083,OXIDE if (j%5==0) else IRON)
			run(left+Y*.045,right+Y*.045,.081,.022,"8a8175")
			if j%4==0:sheet(left,Vector3(.075,.055,.26),"615449")
	for s in [-1.,1.]:
		var a=at(-8.8,.445*s,.13)
		timber(a+Y*.159,Vector3(.154,.74,.165),SOOT,Basis(X,-.22))
		timber(a+(Y-Z)*.17,Vector3(.107,.71,.116),BROWN,Basis(X,-.84))
	for i in range(1,11):
		var t=float(i)/10.
		var d=2.-10.4*t
		var x=-1.97*smoothstep(.0,1.,t)
		var last=-1.97*smoothstep(.0,1.,t-.1)
		if t>.36:timber(at(d,x,.018),Vector3(1.47,.061,.147),SOOT,Basis(Y,-.11))
		for s in [-1.,1.]:
			run(at(d,.445*s+x,.109),at(d+1.04,.445*s+last,.109),.061,.083,IRON)
	timber(at(-8.8,0.,.612),Vector3(1.46,.189,.169))
	bound(at(-8.77,0.,.378),Vector3(1.51,.742,.69),"wood")

func frame(d,first=false):
	var header=3.08 if first else 2.91
	var half=1.86 if first else 1.57
	var w=.293 if first else .206
	var dark="544337" if not first else "73604a"
	for s in [-1.,1.]:
		var angle=Basis(Z,.045*s)
		var pillar=at(d,s*half,header*.5)
		timber(pillar,Vector3(w,header+.12,w),dark,angle)
		bound(pillar,Vector3(w,header,w),"wood",angle)
		for y in [.167,header-.24,header+.022]:
			var joint=at(d,(half+.045*(header*.5-y))*s,y)
			sheet(joint,Vector3(w+.022,.134,w+.015),"5e544a",angle)
			rod(joint+Z*(w*.5),joint+Z*(w*.5+.028),.03,"94826d")
		run(at(d,s*(half-.12),header-.754),at(d,s*(half-.923),header),.112,w*.8,dark,SAWN)
		if first:
			var stripe=at(d-.165,s*(half+.035),1.09)
			block(stripe*1000.,Vector3(209,1260,30),"caaa64",PAINT)
			for i in 5:
				block((stripe+Y*(i*.228-.45)+Z*.019)*1000.,Vector3(245,98,23),SOOT,PAINT,Basis(Z,s*.471))
	var h=at(d,.0,header+.107)
	timber(h,Vector3(2.*half+.52,.287,w+.021),"6b533f")
	bound(h,Vector3(2.*half+.5,.287,w),"wood")
	if first:
		sheet(h+Z*.21,Vector3(2.62,.478,.065),BLUE)
		sheet(h+Z*.244,Vector3(2.51,.403,.012),"2b3f43")
		sign_plate("ШТОЛЬНЯ   04",h+Z*.255,.297,"f1e3bb")
		for s in [-1.,1.]:
			rod(h+X*1.17*s+Z*.218,h+X*1.17*s+Z*.26,.028,"8c8276")
			timber(at(d+.722,s*2.,.96),Vector3(.174,2.47,.19),SOOT,Basis(X,.445))
	spans+=1

func cables():
	for j in 13:
		var d=2.+j*4.5
		frame(d,j==0)
		if j==12:break
		for s in [-1.,1.]:
			run(at(d,s*1.416,2.96),at(d+4.5,s*1.416,2.96),.134,.156,"57473c",SAWN)
		for track in 2:
			var old=at(d,1.259-track*.123,2.769)
			for i in range(1,6):
				var t=i*.2
				var next=at(d+t*4.5,1.259-track*.123,2.769-sin(PI*t)*(.174+.105*track+.087*sin(j)))
				rod(old,next,.019,SOOT,5)
				old=next
		if j%3==0:
			var point=at(d-.3,-1.22,2.35)
			rod(point+Y*.19,point+Y*.63-Z*.264,.026)
			lamp(point,j!=6)

func lamp(p,on):
	rod(p-Y*.17,p-Y*.12,.107)
	rod(p+Y*.114,p+Y*.199,.139,"544a41",8,.088)
	rod(p+Y*.166,p+Y*.27,.066,SOOT)
	for j in 6:
		var a=p+Z.rotated(Y,j*PI/3.)*.092
		rod(a-Y*.13,a+Y*.125,.009,SOOT,4)
	if not on:
		rod(p-Y*.11,p+Y*.112,.064,"807967")
		return
	var glass=MeshInstance3D.new()
	glass.mesh=CylinderMesh.new()
	glass.mesh.height=.227;glass.mesh.radial_segments=8;glass.mesh.rings=1
	glass.mesh.top_radius=.066;glass.mesh.bottom_radius=.066
	var fire=StandardMaterial3D.new()
	fire.albedo_color=Color("e8ce8c")
	fire.emission_enabled=true;fire.emission=Color("e5c18e")
	fire.emission_energy_multiplier=1.9
	glass.material_override=fire
	node.add_child(glass);glass.position=p
	var source=OmniLight3D.new()
	source.light_color=Color("ffd39d")
	source.omni_range=8.7
	source.light_energy=3.82
	source.light_specular=.57
	source.distance_fade_enabled=true
	source.distance_fade_begin=28.;source.distance_fade_length=19.
	node.add_child(source)
	source.position=p+Vector3(.23,-.15,.21)
	lamps.append(source)

func cart(p,angle):
	var basis=Basis(Y,angle)
	stamp=Transform3D(basis,p*1000.)
	block(Vector3(0,293,0),Vector3(816,122,1520),IRON,METAL)
	for s in [-1.,1.]:
		for track in [-1.,1.]:
			var c=Vector3(s*442.,156.,track*503.)
			shaft(c-X*54.,c+X*54.,152.,SOOT,METAL,11)
			shaft(c-X*72.,c+X*72.,56.,LEAD,METAL,8)
		var low=Vector3(s*348.,354.,0.)
		var high=Vector3(s*614.,1120.,0.)
		quad(low-Z*710.,high-Z*710.,high+Z*710.,low+Z*710.,X*s,"884e36",METAL)
		quad(low+Z*710.,high+Z*710.,high-Z*710.,low-Z*710.,-X*s,"4e3930",METAL)
		block(high,Vector3(61,58,1512),"655147",METAL)
		block(Vector3(0.,1122.,s*730.),Vector3(1249.,53.,68.),"64554b",METAL)
		for cross in [-1.,0.,1.]:
			shaft(low+Z*cross*677.,high+Z*cross*677.,32.,IRON,METAL,5)
		var a=Vector3(-348.,354.,710.*s)
		var c=Vector3(-614.,1120.,710.*s)
		quad(a,c,c+X*1228.,a+X*696.,Z*s,"764633",METAL)
		quad(a,c,c+X*1228.,a+X*696.,-Z*s,"452f23",METAL)
		block(Vector3(.0,817.,739.*s),Vector3(485,196,23),"a68655",PAINT)
		var point=p+basis*Vector3(.0,.818,.755*s)
		sign_plate("137",point,.15,"201e1a",angle+(PI if s<0 else 0.))
	stamp=ID
	bound(p+Y*.57,Vector3(1.167,1.13,1.45),"metal",basis)
	skips+=1

func setup(g,root):
	node=root;zone=g.zone;rng.seed=8193
	prepare(zone);begin()
	rails()
	cables()
	cart(at(-5.2,-1.73,.087),-.12)
	cart(at(48.,1.911,.017),.264)
	cart(at(58.5,.0,.027),.0)
	for s in [-1.,1.]:
		for j in 4:
			timber(at(60.+j*.65,s*.876,1.1),Vector3(.191,4.58,.318),BROWN,Basis(Z,1.32*s-j*.19))
		timber(at(59.5,s*.726,1.41),Vector3(.19,4.48,.24),BROWN,Basis(Z,s*.53))
	bound(at(61.4,.0,1.663),Vector3(4.64,3.46,3.7),"wood")
	close_piece("Haulage")
