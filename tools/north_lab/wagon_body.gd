extends RefCounted
# A 4.56 m estate, measured from the wheelbase midpoint. -Z is forward.
# Each moving panel carries its own mesh, rubber trim and window.
const Parts=preload("res://motor_parts.gd")
const HINGES=[Vector3(0,.966,-.966),Vector3(0,1.462,1.975),
	Vector3(-.891,0,-.951),Vector3(.891,0,-.951),
	Vector3(-.891,0,.144),Vector3(.891,0,.144)]
const MOUNTS=[Vector3(0,.594,-1.40),Vector3(0,.60,-2.04),
	Vector3(-.82,.33,-1.39),Vector3(.82,.33,-1.39),
	Vector3(-.82,.33,1.39),Vector3(.82,.33,1.39)]
const BLACK="27282a"
const SEAL="19191c"
const EDGE="949086"
const SEAT="59544e"
const GLASS="7c979d"
const COAT="b5b6ad"
const PAINT="c5c5bb"
var detail
var steering:MeshInstance3D
var wreck=false
var panels=[]
var mounts=[]
var paints=[]
var drawing={}
var pivot=Vector3.ZERO
var skins={}

# Original folded nose, roof and side panel UVs. Prepared panels are in
# vehicle space, so only their own hinges move them. Keep the old fallback
# for installations without the review assets and for the burned shell.
func import_body(zone):
	if wreck or not FileAccess.file_exists("res://art/quay_estate.glb"):return
	var source=zone.make_asset("quay_estate")
	for piece in source.find_children("*","MeshInstance3D",true,false):
		skins[piece.name]=piece.mesh
	source.free()
	for key in ["Shell","Bonnet","Hatch","FrontL","FrontR","BackL","BackR"]:
		if not skins.has(key):
			skins.clear()
			return

func skin(parent,key):
	if skins.is_empty():return
	var metal=MeshInstance3D.new()
	metal.name=key
	metal.mesh=skins[key]
	metal.position=-pivot
	parent.add_child(metal)


func materials(zone):
	for n in ["cloth","",""]:
		var mat=zone.surf("ffffff",n).duplicate()
		mat.vertex_color_use_as_albedo=true
		mat.vertex_color_is_srgb=true
		mat.uv1_world_triplanar=false
		mat.uv1_scale=Vector3.ONE*.56
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		paints.append(mat)
	paints[2].transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	paints[2].albedo_color=Color(1,1,1,.28)
	paints[2].roughness=.34
	# Reuse the submitted wagon's 256 px atlas. Local paint stays fixed on
	# moving surfaces instead of sliding across the body as it drives.
	var sheet=paints[1].duplicate()
	sheet.uv1_scale=Vector3.ONE
	var source=zone.make_asset("car")
	for piece in source.find_children("*","MeshInstance3D",true,false):
		var mat=piece.get_active_material(0)
		if mat is BaseMaterial3D and mat.albedo_texture:
			sheet.albedo_texture=mat.albedo_texture
			if not wreck:
				sheet.roughness=mat.roughness
				sheet.metallic=mat.metallic
				sheet.metallic_specular=mat.metallic_specular
			break
	source.free()
	sheet.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	paints.append(sheet)
	paints[0].uv1_scale=Vector3.ONE*1.05

func quad(a,b,c,d,color,kind=0,tex=Vector4(96,131,143,143)):
	if wreck and kind==2:
		# Leave jagged fragments attached to the lower rubber seal.
		for j in 7:
			if j in [2,3]:continue
			var left=a.lerp(d,j/7.)
			var right=a.lerp(d,(j+1)/7.)
			var tip=left.lerp(right,.33)+(b-a)*(.05+.18*absf(sin(j*4.317+a.z)))
			quad(left,tip,right,left,"889798",1)
		return
	if kind==0 and color==COAT and not wreck:
		color=PAINT;kind=3
	if not drawing.has(kind):
		var batch=SurfaceTool.new()
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
		drawing[kind]=batch
	var st=drawing[kind]
	var n=(c-a).cross(b-a).normalized()
	var tint=Color(color)
	if wreck:
		tint=Color("372d28") if color==COAT else Color("26272a") if kind==3 else tint.darkened(.72)
	var points=[a,b,c,d]
	for idx in [0,1,2,2,3,0]:
		var point=points[idx]
		if kind==3:
			st.set_uv(Vector2(tex.x if idx<2 else tex.z,tex.w if idx in [0,3] else tex.y)/256.)
		st.set_color(tint)
		st.set_normal(n)
		st.add_vertex(point-pivot)

func block(pos,size,col,basis=Basis.IDENTITY):
	var x=basis.x*size.x*.5
	var y=basis.y*size.y*.5
	var z=basis.z*size.z*.5
	for i in 3:
		quad(pos-x-y+z,pos-x+y+z,pos+x+y+z,pos+x-y+z,col)
		quad(pos-x-y-z,pos+x-y-z,pos+x+y-z,pos-x+y-z,col)
		var hold=x
		x=y;y=z;z=hold

func bar(a,b,w,col):
	var aim=(b-a).normalized()
	var across=Vector3.UP if absf(aim.y)<.99 else Vector3.RIGHT
	block((a+b)*.5,Vector3(w,w,a.distance_to(b)),col,Basis.looking_at(aim,across))

func section(parent,name_,center):
	pivot=center
	var m=MeshInstance3D.new()
	parent.add_child(m)
	m.name=name_
	m.position=center
	return m

func finish(m):
	var mesh=ArrayMesh.new()
	for i in drawing:
		var st=drawing[i]
		st.index()
		st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count()-1,paints[i])
	m.mesh=mesh
	drawing.clear()

func build(zone,parent:Node3D,burned:bool):
	wreck=burned
	import_body(zone)
	materials(zone)
	var shell=section(parent,"Estate",Vector3.ZERO)
	skin(shell,"Shell")
	frame()
	cabin()
	finish(shell)
	if not wreck:wheel(parent)
	for i in 6:
		var leaf=section(parent,["Hood","Tailgate","LeftFront","RightFront","LeftRear","RightRear"][i],HINGES[i])
		skin(leaf,["Bonnet","Hatch","FrontL","FrontR","BackL","BackR"][i])
		if i==0:hood()
		elif i==1:rear()
		else:door(i)
		finish(leaf)
		panels.append(leaf)
		if not wreck:
			var joint=Node3D.new()
			parent.add_child(joint)
			joint.position=MOUNTS[i]
			joint.add_child(Parts.model(zone,i))
			mounts.append(joint)
	var far=[shell]+panels
	if not wreck:
		far.append(steering)
		for k in range(2,6):far.append(mounts[k].get_child(0))
	detail=preload("res://coach_detail.gd").new()
	detail.fit(parent,"quay_estate",5,far,Transform3D.IDENTITY,burned)

func pose(angles:Array,parts:Array,roll:float,steer:float):
	if wreck:return
	steering.basis=Basis(Vector3.RIGHT,detail.RAKE)*Basis(Vector3.BACK,steer*3.24)
	for i in 6:
		if i<2:panels[i].rotation.x=angles[i]*(1. if i==0 else -1.)
		else:panels[i].rotation.y=angles[i]*(-1. if i%2==0 else 1.)
		mounts[i].visible=parts[i]
		if i>=2:
			mounts[i].basis=Basis(Vector3.UP,-steer if i<4 else 0.)*Basis(Vector3.RIGHT,roll)
			if detail.loaded:detail.wheels[i-2][0].visible=parts[i]
			detail.swing(i-2,panels[i].rotation.y)
		else:detail.lid(i,panels[i].transform)
	detail.turn(steer)
	detail.spin(roll,steer)

func wheel(parent):
	steering=section(parent,"Steering",Vector3(-.425,.865,-.535))
	for i in 16:
		var a=TAU*i/16.
		var b=TAU*(i+1)/16.
		bar(pivot+Vector3(cos(a),sin(a),0.)*.175,pivot+Vector3(cos(b),sin(b),0.)*.175,.024,SEAL)
	for s in [-1.,1.]:
		bar(pivot,pivot+Vector3(.165*s,-.041,0.),.031,BLACK)
		bar(pivot,pivot+Vector3(.046*s,-.159,0.),.019,BLACK)
	block(pivot,Vector3(.149,.078,.057),BLACK)
	block(pivot+Vector3.BACK*.032,Vector3(.054,.02,.011),EDGE)
	finish(steering)
	steering.rotation.x=preload("res://coach_detail.gd").RAKE

func badge(x,y,z,s):
	block(Vector3(x,y,z),Vector3(.452,.124,.015),SEAL)
	block(Vector3(x,y,z+.01*s),Vector3(.433,.108,.008),"d5cfb4")
	for j in 7:
		var cx=x-.177+j*.054
		block(Vector3(cx-.01,y,z+.016*s),Vector3(.008,.065,.005),BLACK)
		block(Vector3(cx,y+.029,z+.016*s),Vector3(.025,.008,.005),BLACK)
		if j%3!=0:block(Vector3(cx+.012,y+.013,z+.016*s),Vector3(.008,.037,.005),BLACK)
		if j%2:block(Vector3(cx,y-.022,z+.016*s),Vector3(.027,.008,.005),BLACK)
	block(Vector3(x+.188,y+.006,z+.016*s),Vector3(.034,.044,.004),"365567")

func face_details():
	# Ribbed radiator grille, inset quad lamps and amber corners.
	block(Vector3(0,.526,-2.142),Vector3(1.797,.088,.072),COAT)
	block(Vector3(0,.85,-2.156),Vector3(1.773,.056,.067),COAT)
	block(Vector3(0,.701,-2.167),Vector3(.682,.269,.035),EDGE)
	block(Vector3(0,.701,-2.187),Vector3(.647,.244,.016),SEAL)
	for i in 13:block(Vector3((i-6)*.049,.701,-2.198),Vector3(.014,.234,.009),"585351")
	bar(Vector3(-.27,.804,-2.206),Vector3(.27,.598,-2.206),.018,EDGE)
	block(Vector3(0,.701,-2.214),Vector3(.087,.057,.014),BLACK)
	block(Vector3(0,.701,-2.223),Vector3(.059,.019,.005),"868b83")
	for s in [-1.,1.]:
		block(Vector3(.568*s,.701,-2.162),Vector3(.442,.252,.067),SEAL)
		quad(Vector3(.789*s,.589,-2.2),Vector3(.789*s,.817,-2.2),Vector3(.351*s,.817,-2.2),Vector3(.351*s,.589,-2.2),"eee6d1",3,Vector4(181,24,222,50))
		block(Vector3(.848*s,.704,-2.158),Vector3(.102,.246,.062),"9e6b37")
		block(Vector3(.85*s,.767,-2.193),Vector3(.089,.087,.02),"bdb39d")
		block(Vector3(.847*s,.653,-2.194),Vector3(.082,.075,.02),"e69b54")
		block(Vector3(.908*s,.706,-2.109),Vector3(.019,.235,.145),"a57846")
		for z in [-2.203,2.205]:
			block(Vector3(.872*s,.407,z-signf(z)*.089),Vector3(.113,.166,.255),BLACK)
			block(Vector3(.83*s,.413,z+signf(z)*.079),Vector3(.128,.064,.008),SEAL)
		block(Vector3(.778*s,.698,2.149),Vector3(.25,.375,.063),SEAL)
		quad(Vector3(.662*s,.535,2.184),Vector3(.662*s,.86,2.184),Vector3(.898*s,.86,2.184),Vector3(.898*s,.535,2.184),"eee2cd",3,Vector4(112,51,149,69))
		block(Vector3(.782*s,.744,2.19),Vector3(.218,.014,.011),BLACK)
	for s in [-1.,1.]:
		block(Vector3(0,.447,2.276*s),Vector3(1.712,.017,.012),EDGE)
	badge(0,.39,-2.286,-1.)
	block(Vector3(-.63,.261,2.168),Vector3(.096,.077,.176),BLACK)
	block(Vector3(-.63,.261,2.259),Vector3(.074,.054,.01),SEAL)

func frame():
	if skins.is_empty():face_details()
	else:
		badge(0,.39,-2.286,-1.)
		for s in [-1.,1.]:
			block(Vector3(0,.446,2.281*s),Vector3(1.712,.017,.012),EDGE)
			block(Vector3(.882*s,.391,-2.1),Vector3(.095,.162,.26),BLACK)
			block(Vector3(.882*s,.391,2.1),Vector3(.095,.162,.26),BLACK)
	block(Vector3(0,.288,0),Vector3(1.333,.108,4.21),BLACK)
	block(Vector3(0,.327,.096),Vector3(1.78,.076,1.865),SEAL)
	block(Vector3(0,.595,-.958),Vector3(1.62,.57,.067),BLACK)
	block(Vector3(0,.433,1.599),Vector3(1.54,.191,1.121),BLACK)
	block(Vector3(0,.917,-.963),Vector3(1.639,.073,.112),SEAL)
	block(Vector3(0,.28,-1.584),Vector3(1.226,.08,1.109),BLACK)
	block(Vector3(0,.936,-.91),Vector3(1.555,.042,.06),BLACK)
	if not wreck:
		# A pressed bulkhead, strut towers, retainers and parts trays.
		for s in [-1.,1.]:
			var post=Vector3(.586*s,.615,-1.187)
			block(post,Vector3(.139,.406,.234),"444948")
			block(post+Vector3.UP*.202,Vector3(.142,.022,.242),EDGE)
			block(post+Vector3.UP*.219,Vector3(.088,.023,.089),BLACK)
			bar(post+Vector3(0.,-.081,-.115),post+Vector3(0.,-.227,-.499),.038,EDGE)
			for z in [-.087,.084]:
				block(post+Vector3(0,.222,z),Vector3(.021,.018,.021),SEAL)
			# End each rail just below its shelf, not inside the fitted cells.
			var top=.506 if s>.0 else .497
			block(Vector3(s*.548,(top+.3545)*.5,-1.802),Vector3(.194,top-.3545,.256),"454a46")
		block(Vector3(.493,.515,-1.83),Vector3(.303,.018,.233),EDGE)
		block(Vector3(-.483,.506,-1.765),Vector3(.344,.018,.431),EDGE)
		block(Vector3(-.383,.556,-1.895),Vector3(.223,.05,.134),BLACK)
		for h in [.654,.684,.714,.744]:
			bar(Vector3(-.498,h,-1.014),Vector3(.493,h,-1.014),.014,"606662")
		for x in [-.223,.223]:block(Vector3(x,.362,-1.44),Vector3(.083,.067,.866),EDGE)
	for j in [-.45,.184]:
		bar(Vector3(j+.213,.972,-.93),Vector3(j-.199,.986,-.939),.011,BLACK)
		bar(Vector3(j-.26,.955,-.94),Vector3(j-.027,.98,-.939),.014,SEAL)
	block(Vector3(0,1.471,.772),Vector3(1.485,.051,2.395),COAT)
	for s in [-1.,1.]:
		# Raised drip rail, seals and roof rack anchors.
		bar(Vector3(s*.77,1.47,-.417),Vector3(s*.77,1.47,1.968),.025,BLACK)
		if not wreck:
			for t in [-.188,.788,1.724]:
				block(Vector3(s*.62,1.539,t),Vector3(.064,.063,.129),SEAL)
			bar(Vector3(s*.62,1.576,-.213),Vector3(s*.62,1.576,1.778),.038,BLACK)
		for t in [-1.,1.]:
			var dz=t*1.56
			if skins.is_empty():
				for span in [Vector2(1.070,.146),Vector2(1.893,.461)]:
					block(Vector3(s*.917,.634,t*span.x),Vector3(.018,.059,span.y),SEAL)
					block(Vector3(s*.917,.671,t*span.x),Vector3(.016,.009,span.y),EDGE)
			else:
				block(Vector3(s*.914,.778,2.06*t),Vector3(.018,.09,.13),"ac652d" if t<0 else "7d382a")
			block(Vector3(.916*s,.356,t*1.972),Vector3(.011,.093,.386),"868379")
			if skins.is_empty():block(Vector3(s*.896,.839,dz),Vector3(.033,.038,1.131),COAT)
			block(Vector3(s*.775,.708,dz),Vector3(.232,.07,1.141),BLACK)
			block(Vector3(s*.805,.798,dz),Vector3(.179,.121,1.141),COAT)
			block(Vector3(s*.835,.608,dz*1.204),Vector3(.109,.466,.155),BLACK)
			block(Vector3(s*.816,.254,t*1.39+.413),Vector3(.206,.135,.028),SEAL)
		block(Vector3(s*.836,.313,.02),Vector3(.141,.093,1.989),BLACK)
		bar(Vector3(.82*s,.899,-.975),Vector3(.724*s,1.463,-.431),.089,COAT)
		bar(Vector3(.857*s,.899,.096),Vector3(.746*s,1.451,.096),.081,BLACK)
		bar(Vector3(.857*s,.899,1.143),Vector3(.746*s,1.451,1.143),.093,COAT)
		bar(Vector3(.847*s,.904,2.125),Vector3(.736*s,1.447,1.948),.126,COAT)
		block(Vector3(s*.859,.617,.096),Vector3(.094,.556,.066),BLACK)
		block(Vector3(s*.709,.606,-1.521),Vector3(.094,.584,1.167),BLACK)
		block(Vector3(s*.708,.602,1.566),Vector3(.127,.581,1.14),BLACK)
		for k in [-1.,1.]:
			var z=k*1.39
			if wreck:burnt_wheel(s,z)
			for j in 8:
				var a=PI*j/8.
				var b=PI*(j+1)/8.
				var l=Vector3(.906*s,.33+.392*sin(a),z+.392*cos(a))
				var r=Vector3(.906*s,.33+.392*sin(b),z+.392*cos(b))
				quad(l,r,Vector3(.895*s,.883,r.z),Vector3(.895*s,.883,l.z),COAT)
				bar(l,r,.033,BLACK)
				quad(l,r,r-Vector3.RIGHT*.191*s,l-Vector3.RIGHT*.191*s,SEAL)
			block(Vector3(.832*s,.593,k*1.956),Vector3(.134,.582,.369),COAT)
		if skins.is_empty():
			block(Vector3(.823*s,.911,-1.561),Vector3(.148,.074,1.197),COAT)
		else:
			bar(Vector3(.814*s,.953,-.966),Vector3(.814*s,.936,-1.39),.039,COAT)
			bar(Vector3(.814*s,.936,-1.39),Vector3(.814*s,.873,-2.138),.039,COAT)
			bar(Vector3(.857*s,.894,-.965),Vector3(.857*s,.894,-2.136),.036,COAT)
		block(Vector3(.826*s,.899,1.615),Vector3(.15,.066,1.057),COAT)
		bar(Vector3(s*.855,.921,1.134),Vector3(s*.854,.921,2.106),.052,SEAL)
		bar(Vector3(.854*s,.931,2.103),Vector3(.741*s,1.432,1.937),.054,BLACK)
		bar(Vector3(.741*s,1.432,1.119),Vector3(.741*s,1.432,1.955),.041,BLACK)
		bar(Vector3(.854*s,.921,1.155),Vector3(.741*s,1.432,1.155),.047,BLACK)
		quad(Vector3(.854*s,.934,1.18),Vector3(.735*s,1.44,1.18),Vector3(.735*s,1.44,1.949),Vector3(.854*s,.934,2.091),GLASS,2)
	quad(Vector3(-.817,.922,-.97),Vector3(-.72,1.457,-.431),Vector3(.72,1.457,-.431),Vector3(.817,.922,-.97),GLASS,2)
	block(Vector3(0,.632,-2.111),Vector3(1.718,.456,.052),BLACK)
	for s in [-1.,1.]:
		block(Vector3(0,.4,2.194*s),Vector3(1.84,.178,.172),BLACK)


# Flat tyres and iron rims are part of the wreck mesh. A wreck never
# instantiates recoverable wheel parts or responds to the steering.
func burnt_wheel(s,z):
	var center=Vector3(.894*s,.265,z)
	for j in 16:
		var a=TAU*j/16.
		var b=TAU*(j+1)/16.
		var v=Vector3(0,sin(a),cos(a))
		var w=Vector3(0,sin(b),cos(b))
		var l=center+v*.306
		var r=center+w*.306
		l.y=maxf(.002,l.y)
		r.y=maxf(.002,r.y)
		var lip=center+Vector3.RIGHT*s*.015
		quad(l,r,r-Vector3.RIGHT*s*.157,l-Vector3.RIGHT*s*.157,"4d4b49")
		quad(l,r,center+w*.21,center+v*.21,"514f4e")
		quad(center+v*.21,center+w*.21,lip+w*.174,lip+v*.174,"cb9983")
		quad(lip+v*.174,lip+w*.174,center+w*.105,center+v*.105,"8a6653" if j%2 else "322d2e")
		quad(center+v*.105,center+w*.105,lip,center+v*.105,"a98266")

func cabin():
	# Raised shelf leaves room for the medical case handle and the right fuel rack.
	if not wreck:
		block(Vector3(-.211,.863,1.735),Vector3(.709,.022,.474),EDGE)
		block(Vector3(-.211,.845,1.956),Vector3(.712,.021,.028),BLACK)
		for x in [-.548,.126]:
			for z in [1.53,1.935]:block(Vector3(x,.69,z),Vector3(.021,.325,.021),BLACK)
	block(Vector3(0,.795,-.839),Vector3(1.625,.214,.318),SEAL)
	block(Vector3(0,.745,-.661),Vector3(1.524,.064,.04),"483633")
	block(Vector3(0,.544,-.635),Vector3(.344,.359,.152),BLACK)
	block(Vector3(0,.414,-.092),Vector3(.222,.136,1.091),BLACK)
	block(Vector3(.45,.79,-.659),Vector3(.493,.108,.037),BLACK)
	block(Vector3(.45,.78,-.637),Vector3(.113,.017,.018),EDGE)
	for x in [-.698,-.105,.105,.698]:
		block(Vector3(x,.823,-.658),Vector3(.134,.052,.034),BLACK)
		for h in 3:block(Vector3(x,.808+.016*h,-.638),Vector3(.113,.006,.012),SEAL)
	for i in 2:
		block(Vector3(.0,.689-.067*i,-.554),Vector3(.283,.061,.024),SEAL)
		for j in 6:block(Vector3(-.118+.046*j,.676-.067*i,-.539),Vector3(.029,.012,.013),EDGE)
	# Cluster, dual gauges and four small light tiles.
	block(Vector3(-.425,.891,-.717),Vector3(.361,.19,.249),BLACK)
	block(Vector3(-.425,.89,-.587),Vector3(.327,.141,.016),SEAL)
	for x in [-.503,-.347]:
		for j in 12:
			var a=PI*(.17+j*.154)
			block(Vector3(x+.054*sin(a),.894-.054*cos(a),-.576),Vector3(.005,.013,.006),EDGE,Basis(Vector3.BACK,a))
		bar(Vector3(x,.894,-.569),Vector3(x-.037,.923,-.569),.006,"cf603e")
	for j in 4:block(Vector3(-.458+j*.021,.841,-.574),Vector3(.014,.01,.006),"8b7245" if j%2 else "804332")
	bar(Vector3(-.425,.774,-.714),Vector3(-.425,.865,-.535),.053,SEAL)
	bar(Vector3(.0,.472,-.271),Vector3(.0,.662,-.208),.025,EDGE)
	block(Vector3(.0,.662,-.208),Vector3(.069,.068,.078),SEAL)
	bar(Vector3(.0,1.434,-.425),Vector3(.0,1.349,-.369),.016,BLACK)
	block(Vector3(.0,1.327,-.359),Vector3(.268,.083,.037),BLACK)
	block(Vector3(.0,1.327,-.337),Vector3(.246,.065,.012),"7a8887")
	for s in [-1.,1.]:
		block(Vector3(.435*s,1.42,-.211),Vector3(.46,.045,.267),BLACK)
		block(Vector3(.522*s,.568,1.658),Vector3(.232,.168,.689),BLACK)
	for i in 5:block(Vector3(-.362+i*.181,.535,1.675),Vector3(.029,.018,.834),"47443f")
	for s in [-1.,1.]:
		for z in [-.16,.824]:
			var x=s*.425
			block(Vector3(x,.453,z),Vector3(.64,.152,.523),SEAT)
			block(Vector3(x,.816,z+.274),Vector3(.623,.565,.138),SEAT,Basis(Vector3.RIGHT,.145))
			for q in [-1.,1.]:
				block(Vector3(x+.084*q,1.105,z+.312),Vector3(.019,.168,.019),EDGE)
				block(Vector3(x+.264*q,.807,z+.224),Vector3(.093,.482,.104),"433e39",Basis(Vector3.RIGHT,.145))
				block(Vector3(x+.275*q,.501,z-.025),Vector3(.09,.088,.474),"433e39")
			for k in 5:
				block(Vector3(x-.159+.08*k,.822,z+.201),Vector3(.07,.472,.018),"757064",Basis(Vector3.RIGHT,.145))
				block(Vector3(x-.159+.08*k,.523,z-.059),Vector3(.07,.025,.357),"757064")
			block(Vector3(x,1.19,z+.322),Vector3(.355,.159,.146),BLACK)

func hood():
	for s in [-1.,1.]:
		if skins.is_empty():
			bar(Vector3(.624*s,.98,-.989),Vector3(.622*s,.924,-2.104),.014,EDGE)
			bar(Vector3(.638*s,.979,-.989),Vector3(.637*s,.922,-2.104),.015,COAT)
		else:
			bar(Vector3(.739*s,.972,-.976),Vector3(.739*s,.957,-1.39),.009,SEAL)
			bar(Vector3(.739*s,.957,-1.39),Vector3(.739*s,.898,-2.159),.009,SEAL)
		bar(Vector3(.563*s,.93,-1.059),Vector3(.563*s,.874,-2.075),.033,BLACK)
		bar(Vector3(.563*s,.93,-1.059),Vector3(.0,.886,-1.947),.031,BLACK)
	if skins.is_empty():block(Vector3(0,.927,-1.549),Vector3(1.482,.044,1.158),COAT,Basis(Vector3.RIGHT,-.048))

func rear():
	badge(0,.681,2.184,1.)
	block(Vector3(.0,.811,2.181),Vector3(.29,.042,.033),BLACK)
	block(Vector3(.0,.487,2.13),Vector3(1.305,.049,.086),SEAL)
	block(Vector3(0,.701,2.105),Vector3(1.304,.421,.081),COAT)
	quad(Vector3(-.695,.906,2.149),Vector3(-.685,1.436,1.976),Vector3(.685,1.436,1.976),Vector3(.695,.906,2.149),GLASS,2)
	bar(Vector3(-.733,1.439,1.978),Vector3(.733,1.439,1.978),.068,COAT)
	for s in [-1.,1.]:bar(Vector3(s*.688,.904,2.142),Vector3(s*.705,1.44,1.978),.066,COAT)

func door(index):
	var s=-1. if index%2==0 else 1.
	var front=index<4
	var end=.062 if front else 1.018
	var begin=pivot.z
	var a=Vector3(.87*s,.913,begin)
	var b=Vector3(.741*s,1.431,begin+.52 if front else begin)
	var c=Vector3(.741*s,1.431,end if front else 1.09)
	var d=Vector3(.87*s,.913,end if front else 1.09)
	var offset=.866 if skins.is_empty() else .854
	block(Vector3(s*offset,.624,(begin+end)*.5),Vector3(.092,.551,end-begin),COAT)
	for pair in [[a,b],[b,c],[c,d],[d,a]]:bar(pair[0],pair[1],.042,BLACK)
	quad(a,b,c,d,GLASS,2)
	block(Vector3(s*.914,.801 if skins.is_empty() else .837,end-.134),Vector3(.023,.043,.158),BLACK)
	var mid=(begin+end)*.5
	if skins.is_empty():
		block(Vector3(s*.911,.637,mid),Vector3(.017,.056,end-begin),BLACK)
		block(Vector3(s*.916,.671,mid),Vector3(.013,.009,end-begin),EDGE)
	else:
		block(Vector3(s*.907,.624,begin+.004),Vector3(.007,.553,.011),SEAL)
		block(Vector3(s*.907,.624,end-.004),Vector3(.007,.553,.011),SEAL)
	block(Vector3(s*.914,.381,mid),Vector3(.01,.063,end-begin),"868379")
	# Padded door cards, pull handles and window cranks travel with the leaf.
	block(Vector3(s*.81,.628,mid),Vector3(.026,.491,end-begin-.049),BLACK)
	block(Vector3(s*.79,.716,mid),Vector3(.028,.168,end-begin-.099),SEAT)
	block(Vector3(s*.77,.621,mid),Vector3(.078,.043,.422),SEAL)
	block(Vector3(s*.768,.753,begin+.239),Vector3(.033,.031,.154),BLACK)
	block(Vector3(s*.75,.753,begin+.241),Vector3(.007,.016,.099),EDGE)
	bar(Vector3(s*.771,.566,begin+.164),Vector3(s*.761,.51,begin+.237),.016,EDGE)
	block(Vector3(s*.739,.51,begin+.237),Vector3(.058,.025,.025),BLACK)
	if front and not wreck:
		bar(Vector3(s*.881,.873,begin+.144),Vector3(s*1.015,.957,begin+.179),.035,BLACK)
		var face=Basis(Vector3.UP,-s*.174)
		var mount=Vector3(s*1.036,.965,begin+.181)
		block(mount,Vector3(.189,.119,.083),SEAL,face)
		block(mount+face.z*.045,Vector3(.163,.096,.012),"7a8887",face)
