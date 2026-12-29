extends RefCounted
const Bits=preload("res://street_bits.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK

# Street and garden dressing is surveyed before streaming, so the collision
# query used when upgrading a save sees exactly the same obstructions.
static func mark(v,tag,where:Vector2,quarter:int,shape:Vector2,code:int):
	if quarter%2:shape=Vector2(shape.y,shape.x)
	var box=Rect2(where-shape*.5,shape)
	var margin=box.grow(.318)
	if not v.outside.encloses(margin):return false
	for group in [v.footprints,v.restricted,v.front,v.verge,v.parking,v.stops,v.yard_boxes]:
		for r in group:
			if margin.intersects(r):return false
	for r in v.lanes:
		if r.grow(.883).intersects(margin):return false
	for c in v.trees:
		if margin.grow(.414).has_point(c):return false
	for lot in v.stores:
		if margin.grow(2.448).has_point(lot.entry):return false
	var q=v.global(where)
	if v.P.road_sample(q).x<7.864+shape.length()*.5 or v.P.RAIL.reserve(q):return false
	var fall=v.range_y(box)
	if fall.y-fall.x>.236:return false
	v.yard_boxes.append(box)
	v.yards.append([tag,where,quarter,code])
	return true

static func draw_plan(v):
	for lot in v.lots:
		var x=Vector2(lot.front.y,-lot.front.x)
		var k=lot.seed
		var choice=1. if k%3 else -1.
		var half=lot.dim.x*.5
		var side=lot.front
		if lot.type=="flat":continue
		if lot.open:
			var board=lot.entry+x*(half*.706)+side*1.016
			mark(v,"notices",board,lot.q,Vector2(1.279,.49),k)
			if lot.type in ["market","fruit","workshop","grocer","hardware","bar","ranger"]:
				mark(v,"cage",lot.entry-x*(half-.971)+side*1.006,lot.q,Vector2(1.196,1.001),k)
			var home=lot.at-side*(lot.dim.y*.5+1.812)
			for sign_ in [-1.,1.]:
				var delivery=sign_==choice
				var target=home+x*(half*.466*sign_)
				var tag="returns" if delivery else "bins"
				mark(v,tag,target,(lot.q+2)%4,Vector2(3.349,2.392),k+int(sign_))
		elif lot.type=="work" or lot.type=="shed":
			var spot=lot.at+x*(half+1.796)*choice+side*.094
			if lot.type=="work" or k%4==0:
				var kind="returns" if k%5==1 or lot.type=="work" else "logs"
				mark(v,kind,spot,posmod(lot.q+int(choice),4),Vector2(2.907,2.164),k)
		elif lot.type=="walkup":
			mark(v,"bins",lot.entry+x*(half*.628)*choice+side*1.794,lot.q,Vector2(3.151,2.114),k)
			if k%2:mark(v,"notices",lot.entry-x*choice*2.533+side*.76,lot.q,Vector2(1.264,.544),k)
		else:
			if k%5:
				var gap=lot.entry+x*choice*maxf(half*.61,2.522)+side*1.095
				if k%3:mark(v,"bench",gap,lot.q,Vector2(2.257,1.112),k)
				else:mark(v,"logs",gap,lot.q,Vector2(2.74,1.243),k)
			if k%4==1 or (not v.town and k%2):
				var gap=lot.at-side*(lot.dim.y*.5+5.5)+x*choice*(half*.51)
				var tag="glasshouse" if k%3 else "hutch"
				var extent=Vector2(3.211,4.246) if tag=="glasshouse" else Vector2(2.976,1.819)
				mark(v,tag,gap,(lot.q+2)%4,extent,k)

var m:RefCounted
var cache={}
var counts={}

func bake(p,kind,variant):
	# Limited templates, shared across all streets. Small print has a
	# separate index buffer for close-up viewing. Bins and paper debris
	# get a different fade range to garden sheds.
	var key=kind+str(variant)
	if cache.has(key):return cache[key]
	m=Bits.new()
	var plan=[]
	var far=83.
	match kind:
		"notices":board(variant);plan=[1.276,1.932,.212,"wood"]
		"bench":bench(variant);plan=[1.642,.763,.512,"wood"]
		"cage":trolley(variant);plan=[.81,1.081,.725,"metal"]
		"returns":pallets(variant);plan=[2.201,.953,1.212,"wood"]
		"bins":dumpster(variant);plan=[1.706,1.258,.974,"metal"]
		"logs":timber(variant);plan=[2.462,1.176,.898,"wood"]
		"glasshouse":greenhouse(variant);plan=[2.923,2.266,3.954,"metal"];far=198.
		"hutch":hutch(variant);plan=[2.371,1.765,1.214,"wood"];far=130.
	var section=m.submit(p,"Detail",far)
	var mesh=section.mesh
	section.free()
	cache[key]=[mesh,plan,far]
	if not kind in counts:counts[kind]=[m.all.size()/3,m.mid.size()/3]
	m=null
	return cache[key]

func install(v,p):
	for mark_ in v.yards:
		var q=mark_[1]
		var category=mark_[0]
		var parity=posmod(mark_[3],4)
		var batch=bake(p,category,parity)
		var panel=MeshInstance3D.new()
		panel.name=category
		panel.mesh=batch[0]
		panel.material_override=Bits.material
		panel.visibility_range_end=batch[2]
		panel.visibility_range_end_margin=7.
		panel.position=Vector3(q.x,v.spot(q).y,q.y)
		panel.rotation.y=mark_[2]*PI*.5
		p.add_child(panel)
		if category=="bench":preload("res://seat_map.gd").planks(p,panel.transform,parity,"garden")
		var bounds=batch[1]
		p.block(panel.position+U*(bounds[1]*.5-.027),Vector3(bounds[0],bounds[1]+.089,bounds[2]),bounds[3],panel.basis)
		if category=="bins":
			var side=1. if parity%2 else -1.
			var pos=q+Vector2(panel.basis.x.x,panel.basis.x.z)*side*1.129
			p.prop("GarbageBag",Vector3(pos.x,v.spot(pos).y-.017,pos.y),.638+parity*.071,parity*.842,false)
			if parity%2:
				var b=q-Vector2(panel.basis.x.x,panel.basis.x.z)*1.164
				p.prop("metaltrashcan_beaten_filled",Vector3(b.x,v.spot(b).y-.015,b.y),.814,parity*.674,false)
	p.set_meta("yard_detail",counts)

func board(k:int):
	var tint=[Bits.INK,Bits.CORK,Bits.SAGE,Bits.TAR][k]
	for side in [-1.,1.]:m.box(X*(side*.523)+U*.839,Vector3(.082,2.049,.093),Bits.TAR)
	var a=U*1.326
	m.box(a,Vector3(1.213,.949,.083),tint)
	m.box(a+Z*.047,Vector3(1.121,.843,.021),Bits.KRAFT)
	for side in [-1.,1.]:m.box(a+U*.531+Z*.08*side,Vector3(1.326,.042,.198),tint,Basis(X,side*.212))
	for j in 5+k:
		var r=Basis(Z,sin(j*3.076+k*1.855)*.227)
		var b=a+Z*(.067+j*.009)+X*(j%4-1.5)*.257+U*(.371*(j/4)-.211+.071*sin(j+k))
		var col=Bits.IVORY if (j+k)%2 else Bits.MANILA
		m.sheet(b,r.x*.212,r.y*.293,col)
		m.sheet(b+Z*.002+r.y*.084,r.x*.159,r.y*.046,Bits.RUST if j%2 else Bits.SAGE)
		m.close_up=true
		for i in 3:m.sheet(b+Z*.002-r.y*(.027*i),r.x*(.105+i*.009),r.y*.012,Bits.FONT)
		m.close_up=false

func bench(k:int):
	var tint=[Bits.TAR,Bits.SAGE,Bits.CORK,Bits.INK][k]
	for sign_ in [-1.,1.]:
		var end=X*sign_*.59
		for v in [-1.,1.]:m.box(end+U*.141+Z*v*.198,Vector3(.099,.526,.087),Bits.TAR)
		m.box(end+U*.374,Vector3(.092,.094,.582),Bits.TAR)
		m.box(end+U*.559-Z*.252,Vector3(.079,.514,.074),Bits.TAR,Basis(X,-.123))
	for i in 4:
		m.box(U*.443+Z*(i-1.5)*.13,Vector3(1.74,.063,.118),tint if i%2 else Bits.CORK)
	for i in 2:
		m.box(U*(.609+i*.143)-Z*(.209+i*.023),Vector3(1.734,.121,.066),tint,Basis(X,-.123))
	if k==1:m.bucket(X*.485+U*.474-Z*.039,Bits.STEEL)
	if k==2:m.carton(-X*.344+U*.474,-.038,2,true,.651)

func trolley(k:int):
	m.box(U*.182,Vector3(.844,.074,.746),Bits.STEEL)
	for i in [-1.,1.]:
		var x=X*.387*i
		for s in [-1.,1.]:
			var a=x+Z*(s*.329)
			m.arc(a-X*.031+U*.068,.073,.073,X*.063,Bits.BLACK,8,true)
			m.box(a+U*.666,Vector3(.037,1.088,.037),Bits.STEEL)
		for j in range(5):
			var a=U*(.265+j*.219)
			m.box(a+x,Vector3(.021,.036,.697),Bits.STEEL)
			m.box(a+Z*.34*i,Vector3(.803,.025,.027),Bits.SAGE)
		m.close_up=true
		for j in range(5):
			m.box(x+U*.668+Z*(j-2)*.118,Vector3(.018,.818,.017),Bits.SAGE)
			m.box(X*(j-2)*.134+U*.668+Z*.34*i,Vector3(.017,.819,.017),Bits.SAGE)
		m.close_up=false
	m.carton(U*.221,.131,k,k%2==1,.831)
	m.carton(U*.618,-.102,k+2,true,.691)

func pallet(at:Vector3,yaw:float):
	var r=Basis(U,yaw)
	for i in [-1,0,1]:
		var q=at+r.x*.481*i
		m.box(q+U*.017,Vector3(.145,.033,.932),Bits.CORK,r)
		for j in [-1,0,1]:
			m.box(q+U*.076+r.z*.359*j,Vector3(.139,.086,.121),Bits.TAR,r)
	for i in 5:m.box(at+U*.139+r.z*(i-2)*.19,Vector3(1.239,.046,.131),Bits.KRAFT if i%3 else Bits.CORK,r)

func pallets(k:int):
	for i in range(2+k%2):
		pallet(X*.553+U*(i*.161),sin(k+i)*.088)
	pallet(-X*.724,-.158)
	m.carton(-X*.799+U*.174-Z*.144,-.231,k,false,1.36)
	m.carton(-X*.718+U*((.294+.027*(k%4))*1.36+.18),-.139,k+1,true,1.013)
	m.carton(X*.519+U*.161*(2+k%2),.212,k+2,true,1.338)
	if k%2:m.bucket(Z*.67-X*.123,Bits.SAGE,1.091)

func dumpster(k:int):
	var wall=[Bits.SAGE,Bits.INK,Bits.RUST,Color("5b6968")][k]
	for side in [-1.,1.]:
		m.box(U*.633+Z*.476*side,Vector3(1.638,.958,.055),wall)
		m.box(U*.625+X*.785*side,Vector3(.064,.972,.911),wall)
		for t in [-1.,1.]:
			var end=X*.684*side+Z*.39*t
			m.arc(end-X*.05+U*.098,.116,.116,X*.096,Bits.BLACK,9,true)
		m.box(U*1.081+Z*side*.501,Vector3(1.704,.092,.061),Bits.STEEL)
		m.box(U*.741+X*.827*side,Vector3(.047,.037,.545),Bits.STEEL)
		for j in range(-3,4):
			m.box(X*j*.219+U*.599+Z*.511*side,Vector3(.05,.757,.053),wall)
	m.box(U*.226,Vector3(1.621,.101,.913),Bits.INK)
	if k%2==1:
		m.box(U*1.148,Vector3(1.711,.131,1.129),Bits.BLACK)
		for i in 8:m.box(X*(i-3.5)*.201+U*1.221,Vector3(.062,.047,1.012),Bits.BLACK)
	else:
		m.carton(-X*.422+U*.752,-.13,k,true,1.173)
		m.carton(X*.238+U*.711,.244,k+1,true,1.352)
	m.box(U*.732+Z*.537,Vector3(.649,.344,.04),Bits.IVORY)
	m.sheet(U*.774+Z*.567,X*.436,U*.085,wall)
	for i in range(3):m.sheet(U*(.701-.026*i)+Z*.564,X*.311,U*.009,Bits.TAR)

func timber(k:int):
	for j in 4:
		var z=sin(k*1.212+j*1.034)*.047
		for i in range(9-j):
			var base=X*(i+.5*j-4)*.235+U*(.104+j*.201)-Z*(.405+z)
			var r=.113+sin(j*21.+i*12.531)*.011
			m.arc(base,r,r*.957,Z*(.768+z),Bits.TAR if (i+j)%2 else Bits.CORK,7,true)
			m.close_up=true
			m.arc(base+Z*(.77+z),r*.863,r*.866,Z*.021,Bits.KRAFT,7,true)
			m.close_up=false
	for i in [-1.,1.]:
		m.box(X*i*1.147+U*.479,Vector3(.116,1.322,.13),Bits.TAR)
		m.box(X*i*.624+U*.928,Vector3(1.296,.07,.996),Bits.INK if k%2 else Bits.SAGE,Basis(Z,-.111*i))

func greenhouse(k:int):
	var frame=Bits.SAGE if k%2 else Bits.IVORY
	var pane=[Color("65797b"),Color("707d7d"),Color("687376"),Color("727979")]
	m.box(U*.07,Vector3(2.936,.377,3.962),Bits.STEEL)
	for col in range(6):
		var center_z=-1.936+col*.7744
		for sign_ in [-1.,1.]:
			var a=Z*center_z+X*sign_*1.434
			var b=a+U*1.937
			var c=Z*center_z+U*2.617
			m.strap(a,b,.061,.073,frame)
			m.strap(b,c,.063,.079,frame)
			if col==5:continue
			var idx=posmod(k+int(sign_)+col,4)
			m.sheet(a+U*1.064+Z*.388,Z*.779,U*1.703,pane[idx],.493)
			var opening=k==1 and col==3 and sign_>0
			var rib=b-c
			var q=b+Z*.387-rib*.5
			m.sheet(q,rib,Z*.779,pane[(idx+1)%4],.871)
			if opening:
				m.sheet(q+U*.141,rib+U*.243,Z*.768,pane[idx])
				m.strap(c+U*.029,b+U*.269,.039,.031,frame)
				m.strap(c+U*.029+Z*.774,b+U*.269+Z*.774,.039,.031,frame)
			m.close_up=true
			m.strap(a+U*1.095,a+U*1.095+Z*.776,.024,.015,frame)
			for i in 2:
				var v=a+U*(.427+i*.494)+Z*(.288+i*.271)
				m.sheet(v+X*.013*sign_,Z*.139,U*.349,pane[(i+k)%4],.708)
			m.close_up=false
	for side in [-1.,1.]:
		var q=Z*(side*1.936)
		m.sheet(q+U*1.074,X*2.867,U*1.729,pane[k],.389)
		m.sheet(q+U*2.094,X*1.561,U*.328,pane[1])
		for sign_ in [-1.,1.]:
			var edge=q+U*1.931+X*sign_*1.431
			m.quad(edge,q+U*2.621,q+U*2.267,q+U*1.93,pane[k])
			m.box(q+X*.758*sign_+U*1.021,Vector3(.049,1.837,.073),frame)
			var band=X*sign_*1.434
			for high in [.264,1.914]:m.box(band+U*high,Vector3(.057,.067,3.914),frame)
		m.box(q+U*1.91,Vector3(2.922,.066,.076),frame)
		m.box(q+U*1.023+Z*.033*side,Vector3(.918,1.883,.079),frame)
		for j in 2:m.box(q+Z*.088*side+U*(.619+j*.832),Vector3(.776,.766,.05),pane[(j+k)%4])
		m.box(q+Z*.145*side+U*1.147+X*.407,Vector3(.027,.166,.088),Bits.INK)
	m.box(U*2.605,Vector3(.101,.071,3.971),frame)

func hutch(k:int):
	for side in [-1.,1.]:
		for t in [-1.,1.]:
			m.box(X*1.127*side+U*.675+Z*t*.521,Vector3(.106,1.639,.104),Bits.TAR)
		m.box(X*side*.609+U*1.672,Vector3(1.412,.088,1.528),Bits.SAGE,Basis(Z,-side*.29))
	m.box(U*1.013,Vector3(2.336,1.116,1.148),Bits.CORK)
	m.box(U*.452,Vector3(2.447,.132,1.224),Bits.TAR)
	for i in [-1.,1.]:
		m.box(U*.977+X*i*.566+Z*.576,Vector3(.981,.803,.067),Bits.BLACK if i<.0 else Bits.TAR)
		m.strap(X*i*1.109+Z*.624+U*.543,X*i*.136+Z*.624+U*1.384,.076,.049,Bits.KRAFT)
		m.close_up=true
		for j in 8:
			m.box(U*(.647+.099*j)+X*i*.566+Z*.61,Vector3(.989,.016,.032),Bits.KRAFT)
			m.box(U*.977+X*(i*.566+(j-3.5)*.121)+Z*.61,Vector3(.016,.815,.029),Bits.KRAFT)
		m.close_up=false
	if k%2==0:m.bucket(X*.545+Z*.639, Bits.STEEL)
