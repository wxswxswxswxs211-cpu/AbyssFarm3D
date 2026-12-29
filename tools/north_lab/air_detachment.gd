extends RefCounted

# East apron, refitted as a two-tent relief detachment. The centre aisle,
# not the cloth opening alone, sets the clearance for the largest carrier.
const BAYS=[13.,21.]
static func build(s,i):
	if i not in [0,3,9]:return
	var p=s.p
	var web=p.zone.surf("3e4738","cloth")
	var pipe=p.zone.surf("45463e","steel")
	var hem=p.zone.surf("a79f7a","cloth")
	if i==0:
		for x in BAYS:
			tent(s,x,web,pipe,hem)
		var post=Vector3(7.44,0.,4.18)
		p.box(post+Vector3(0.,1.05,0.),Vector3(.09,2.13,.09),pipe,"metal")
		p.box(post+Vector3(0.,1.74,.06),Vector3(2.28,.58,.064),s.trim)
		p.box(post+Vector3(0.,1.74,.094),Vector3(2.22,.53,.031),pipe)
		p.sign_text("КПП  04   →",post+Vector3(0.,1.74,.119),.245,"d4ceac")
		for x in [7.21,11.85,22.68]:
			cover(s,Vector3(x,0.,8.44),hem,web)
		for j in 3:
			var mark=Vector3(26.08+j*.43,0.,1.08+j*.83)
			p.tube(mark+Vector3.UP*.444,.315,.895,pipe,true)
			for y in [.038,.305,.622,.88]:p.tube(mark+Vector3.UP*y,.325,.033,s.iron)
			p.tube(mark+Vector3(.15,.903,.09),.05,.02,s.trim)
			p.tube(mark+Vector3.UP*.456,.32,.129,s.ochre)
		# A short aerial and field phone cable identify the signals bay.
		var mast=Vector3(8.31,0.,-4.48)
		for k in 3:
			p.strut(mast+Vector3.UP*(k*2.4),mast+Vector3.UP*(k*2.4+2.6),.125-.032*k,pipe)
			p.strut(mast+Vector3.UP*(k*2.4+.36),mast+Vector3.UP*(k*2.4+.46),.155-.028*k,hem)
		for j in 5:
			var b=mast+Vector3.UP*(6.32+j*.224)
			var f=Vector3.RIGHT*(.628-float(j)*.072)
			p.strut(b-f,b+f,.028,s.iron)
		p.strut(mast+Vector3.UP*5.82,mast+Vector3(-1.22,.04,3.42),.016,hem)
		p.strut(mast+Vector3.UP*5.82,mast+Vector3(2.4,.04,-1.26),.016,hem)
		p.strut(mast+Vector3.UP*5.82,mast+Vector3(-2.0,.04,-2.34),.016,hem)
		for n in 2:
			var k=Vector3(16.75+n*.91,.0,-4.21)
			trunk(s,k,pipe,web)
		trunk(s,Vector3(17.21,.416,-4.24),pipe,web)
		p.block(Vector3(17.2,.421,-4.24),Vector3(1.81,.847,.623),"wood")
	else:
		var label="МТО   03" if i==3 else "РЕЗЕРВ   09"
		p.box(Vector3(-3.61,2.54,3.641),Vector3(2.1,.55,.072),pipe)
		p.sign_text(label,Vector3(-3.61,2.54,3.686),.205,"e2dcbf")
		for x in [-3.61,3.61]:cover(s,Vector3(x,0.,8.1),hem,web)

static func trunk(s,v,pipe,web):
	var p=s.p
	p.box(v+Vector3.UP*.213,Vector3(.874,.399,.571),web)
	p.box(v+Vector3.UP*.33,Vector3(.897,.062,.583),pipe)
	for d in [-1.,1.]:
		p.box(v+Vector3(.36*d,.207,.0),Vector3(.04,.42,.595),pipe)
		p.box(v+Vector3(.297*d,.305,.302),Vector3(.048,.109,.021),s.trim)
		p.box(v+Vector3(.297*d,.269,.327),Vector3(.042,.059,.035),s.iron)
	p.sign_text("04-36",v+Vector3(.0,.207,.296),.113,"b6b591")

static func canopies(bounds,a):
	for x in BAYS:bounds.append(Rect2(a.x+x-2.56,a.z-5.23,5.12,6.46))

# A continuous, tensioned fabric sheet between two pairs of ridge ribs.
# Per metre UVs keep folds the same size in the skirt and the fly.
static func sheet(st,a,b,c,d,cols:int,rows:int,slack:Vector3,shade:float):
	var length=a.distance_to(b)
	var drop=a.distance_to(c)
	for j in rows:
		for i in cols:
			for k in ([0,1,2] if b==d and i==cols-1 else [0,1,2,2,1,3]):
				var u=float(i+(k&1))/cols
				var v=float(j+(k>>1))/rows
				var sag=sin(PI*u)*sin(PI*v)
				var tuck=.29*sin(u*10.*PI+v*.53)+.16*sin(PI*v*4.-u*5.)+.12*sin(u*26.2+v*1.3)
				var fold=1.+tuck*(1.-v*.38)
				var point=a.lerp(b,u).lerp(c.lerp(d,u),v)+slack*sag*fold
				var value=shade*(.965+.036*sin(u*PI)+.09*tuck-.16*v*v*v)
				st.set_color(Color(value,value,value))
				st.set_uv(Vector2(u*length,v*drop))
				st.add_vertex(point)

static func tent(s,x,web,pipe,hem):
	var p=s.p
	var a=Vector3(x,0.,-2.)
	var tarp=p.zone.surf("73755a" if x<16. else "656c5a","cloth").duplicate()
	tarp.cull_mode=BaseMaterial3D.CULL_DISABLED
	tarp.vertex_color_use_as_albedo=true
	tarp.roughness=.97
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(tarp)
	var ridge=a+Vector3.UP*2.982
	p.strut(ridge-Vector3.BACK*3.31,ridge+Vector3.BACK*3.31,.084,pipe)
	p.block(a+Vector3(0.,1.,-3.),Vector3(4.91,2.,.089),"cloth")
	p.block(a+Vector3(0.,2.35,3.),Vector3(4.97,.38,.09),"cloth")
	p.box(a+Vector3.UP*.019,Vector3(4.92,.078,6.06),web,"wood")
	for side in [-1.,1.]:
		var shoulder=a+Vector3(2.43*side,2.089,0.)
		var heel=a+Vector3(2.47*side,.022,0.)
		p.block(heel+Vector3.UP*1.02,Vector3(.094,2.12,6.),"cloth")
		p.block(a+Vector3(1.69*side,1.06,3.01),Vector3(1.53,2.11,.083),"cloth")
		p.block(ridge+Vector3(side*1.22,-.492,0.),Vector3(2.66,.079,6.37),"cloth",Basis(Vector3.BACK,-side*.351))
		p.strut(heel-Vector3.BACK*3.,heel+Vector3.BACK*3.,.105,web)
		p.strut(shoulder-Vector3.BACK*3.25,shoulder+Vector3.BACK*3.25,.063,web)
		for j in 4:
			var z=Vector3(0.,0.,j*2.-3.)
			var post=shoulder+z
			var guy=heel+z+Vector3.RIGHT*(side*.835)
			p.strut(heel+z,post,.059,pipe)
			p.strut(post,ridge+z,.086,pipe)
			p.strut(post+Vector3.UP*.024,guy,.018,hem)
			p.strut(guy-Vector3.UP*.05,guy+Vector3(-side*.05,.241,0.),.047,pipe)
			if j==3:continue
			var dz=Vector3.BACK*2.
			var edge=Vector3.BACK*(.22 if j==0 else .0)
			var tail=Vector3.BACK*(.22 if j==2 else .0)
			var e=Vector3(.116*side,-.036,0.)
			sheet(st,post,post+dz,heel+z,heel+z+dz,14,6,Vector3(-side*.111,.032,0.),.91)
			sheet(st,ridge+z-edge,ridge+z+dz+tail,post+e-edge,post+e+dz+tail,12,7,Vector3(.0,-.128,.0),1.)
			var slit=post+Vector3(.094*side,-.766,1.)
			p.box(slit,Vector3(.04,.743,1.16),web)
			p.box(slit+Vector3(.026*side,0.,0.),Vector3(.024,.577,1.025),s.ink)
			for k in 13:p.box(slit+Vector3(.052*side,0.,(k-6)*.08),Vector3(.02,.58,.018),pipe)
			p.strut(slit+Vector3(.06*side,.31,-.621),slit+Vector3(.06*side,.31,.621),.14,web)
		for end in [-1.,1.]:
			var z=Vector3(0.,0.,end*3.023)
			var edge=shoulder+z
			var centre=a+Vector3.UP*2.089+z
			sheet(st,ridge+z,edge,centre,edge,5,4,Vector3(0.,0.,-.031*end),1.)
			var gap=.957 if end>0. else .0
			sheet(st,edge,centre+Vector3.RIGHT*gap*side,heel+z,a+z+Vector3.RIGHT*gap*side,14,9,Vector3(.023*side,.01,-.069*end),.95)
			p.strut(edge,ridge+z,.085,web)
		var door=a+Vector3(side*.939,0.,3.063)
		p.strut(door,door+Vector3.UP*2.118,.065,pipe)
		for k in 2:
			p.strut(door+Vector3(.051*k*side,.08,.05),door+Vector3((.09+.097*k)*side,2.071,.049),.147,web)
		for h in [.52,1.52]:p.box(door+Vector3(.074*side,h,.053),Vector3(.282,.093,.23),hem)
		cot(s,a+Vector3(1.555*side,0.,-1.64),side,pipe,web,hem)
		if side<0. or x>16.:cot(s,a+Vector3(1.555*side,0.,1.26),-side,pipe,web,hem)
		else:radio(s,a+Vector3(1.735,.0,1.48),pipe,web)
	var tent_skin=MeshInstance3D.new()
	tent_skin.name="FlySheet"
	st.index()
	st.generate_normals()
	tent_skin.mesh=st.commit()
	tent_skin.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	p.add_child(tent_skin)
	var flap=a+Vector3(0.,2.149,3.129)
	p.strut(flap-Vector3.RIGHT*1.134,flap+Vector3.RIGHT*1.134,.16,web)
	for n in [-.75,.75]:p.box(flap+Vector3.RIGHT*n,Vector3(.068,.18,.18),hem)
	p.sign_text("04  /  А" if x<16. else "04  /  Б",flap+Vector3(.0,.332,.019),.222,"e8e0bd")
	p.box(a+Vector3.UP*2.546,Vector3(.08,.7,.07),pipe)
	p.box(a+Vector3.UP*2.211,Vector3(.58,.094,.183),s.bulb)
	p.lamp(a+Vector3.UP*2.05,"ffdeb1",4.2,1.38,.69)

static func cot(s,q,side,pipe,web,hem):
	var p=s.p
	p.block(q+Vector3.UP*.26,Vector3(.793,.42,1.976),"cloth")
	p.box(q+Vector3.UP*.426,Vector3(.765,.093,1.978),web)
	for n in [-1.,1.]:
		var pole=q+Vector3.RIGHT*(.388*n)
		p.strut(pole+Vector3(0.,.463,-1.033),pole+Vector3(0.,.463,1.033),.043,pipe)
		for v in [-.8,0.,.8]:
			p.strut(pole+Vector3(.026*n,.083,v),q+Vector3(-.376*n,.445,v),.041,pipe)
	p.box(q+Vector3(.0,.483,-.207*side),Vector3(.754,.062,1.375),s.trim)
	for k in 3:
		var a=q+Vector3(.0,.51,.35*side)
		p.strut(a+Vector3(-.38,.026,k*.045*side),a+Vector3(.38,.026,k*.045*side),.047,hem)
	p.tube(q+Vector3(.0,.558,.725*side),.119,.606,hem,false,Vector3.RIGHT)

static func radio(s,q,pipe,web):
	var p=s.p
	p.box(q+Vector3.UP*.414,Vector3(.852,.713,1.474),s.bark,"wood")
	p.box(q+Vector3.UP*.81,Vector3(.912,.074,1.516),s.trim)
	p.box(q+Vector3(.0,1.06,.286),Vector3(.512,.404,.712),pipe)
	p.box(q+Vector3(-.23,1.092,.273),Vector3(.099,.297,.617),s.ink)
	p.box(q+Vector3(-.284,1.124,.19),Vector3(.015,.16,.319),web)
	for i in 4:p.tube(q+Vector3(-.293,.976,.088+i*.115),.033,.074,s.trim,false,Vector3.RIGHT)
	p.strut(q+Vector3(.12,1.21,.24),q+Vector3(.16,1.89,.24),.018,s.iron)
	p.box(q+Vector3(.0,.87,-.335),Vector3(.543,.037,.371),s.pearl,"",.22)
	p.box(q+Vector3(.0,1.275,.286),Vector3(.191,.038,.496),s.iron)
	for dz in [-.17,.17]:
		p.box(q+Vector3(.0,1.32,.286+dz),Vector3(.044,.091,.037),pipe)
	p.box(q+Vector3(.0,1.37,.286),Vector3(.051,.048,.388),pipe)
	for n in 13:
		p.box(q+Vector3(-.301,1.12,.072+n*.021),Vector3(.007,.113 if n%3==0 else .061,.006),s.pearl)
		p.box(q+Vector3(-.156+n*.026,1.092,.65),Vector3(.014,.184,.016),s.trim)

# Staggered woven sandbags. One collision hull, one mesh per wall.
static func cover(s,at,hem,web):
	var p=s.p
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(hem)
	p.block(at+Vector3.UP*.372,Vector3(2.62,.758,.61),"cloth")
	for tier in 4:
		for i in 4:
			var q=at+Vector3((i-1.65+.323*(tier%2))*.635,tier*.182+.068,-.043*tier+.042*cos(i*3.+tier))
			var shade=.71+sin(i*7.+tier*2.)*.111
			var tint=Color(shade,shade,shade)
			var frame=Basis(Vector3.UP,.094*sin(i*35.+tier*8.1))
			for ix in 4:
				for j in 8:
					for k in [0,1,2,2,1,3]:
						var lon=(ix+(k&1))*.25
						var ang=(j+(k>>1))*PI*.25
						var flat=[.08,.957,1.,.943,.08][int(lon*4)]
						var pt=Vector3((lon-.5)*.783,.128*flat*signf(cos(ang))*pow(absf(cos(ang)),.64),.301*flat*signf(sin(ang))*pow(absf(sin(ang)),.61))
						st.set_color(tint)
						st.set_uv(Vector2(lon,ang*.25))
						st.add_vertex(q+frame*pt)
			if tier>0 and i==0:p.strut(q+Vector3(-.33,0.,-.1),q+Vector3(-.33,0.,.1),.039,web)
	st.index()
	st.generate_normals()
	var m=MeshInstance3D.new()
	m.mesh=st.commit()
	m.name="Revetment"
	m.material_override=hem.duplicate()
	m.material_override.vertex_color_use_as_albedo=true
	m.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
	p.add_child(m)
