extends "res://borough_yards.gd"
# Street fittings share their geometry and a weathered paint shader. Only
# the lampholder casts light. Signs and poles are never emissive in daylight.
const PEARL=Color("d2cdbb")
const AQUA=Color("43636c")
const UMBER=Color("705849")
const ZINC=Color("858885")
const SLATE=Color("384344")
const PUTTY=Color("a89f8d")
const STONE=Color("858278")
const CRIMSON=Color("864233")
const GREEN=Color("3a5244")
const GLASS=Color("748580")
const FOG=Color("b8bbae")
const RAIL=Color("414945")
const OXIDE=Color("744a37")
const CREAM=Color("cfc4ae")
const STREET=["УЛ. ТОПОЛЕЙ","УЛ. МИРА","УЛ. ВЫСОКАЯ","УЛ. КИРОВА","ЗАВОДСКАЯ","УЛ. ПОЛЕВАЯ","УЛ. БЕРЁЗ","УЛ. РЕЧНАЯ"]
const STOPS=["ПОЧТА","ПРИЧАЛ","СОСНЫ","ВЕРХНЯЯ","ЛЕСНАЯ","НОВЫЙ РЫНОК","САДЫ","ГОСТИНИЦА"]
const MODEL={
	"post":[.227,7.622,.228,"stone",242.],"signal":[.124,3.416,.127,"metal",131.],
	"tree":[.0,.0,.0,"",48.],"rail":[3.174,1.043,.116,"metal",118.],
	"rack":[2.211,.727,.804,"metal",91.],"hydrant":[.461,.872,.347,"metal",68.],
	"crate":[1.378,1.318,.766,"metal",93.],"planter":[1.934,.495,.969,"stone",121.],
	"bench":[1.699,.783,.525,"wood",91.],"canopy":[5.39,2.867,1.732,"",178.]}
var street_mat

func template(p,tag,colour):
	var key=tag+str(colour)
	if cache.has(key):return cache[key]
	m=Bits.new()
	match tag:
		"post":lantern(colour)
		"tree":tree_well(colour)
		"canopy":shelter(colour)
		"rack":cycle_hoops(colour)
		"hydrant":hydrant(colour)
		"crate":mail(colour)
		"planter":planter(colour)
		"rail":fence(colour)
		"signal":direction(colour)
		"bench":bench(colour)
	var mesh_node=m.submit(p,tag,MODEL[tag][4])
	cache[key]=mesh_node.mesh
	mesh_node.free()
	if not counts.has(tag):counts[tag]=[m.all.size()/3,m.mid.size()/3]
	m=null
	return cache[key]

func rising(v,q):
	var dx=v.spot(q+Vector2.RIGHT*.873).y-v.spot(q-Vector2.RIGHT*.873).y
	var dz=v.spot(q+Vector2.DOWN*.873).y-v.spot(q-Vector2.DOWN*.873).y
	return Basis(Quaternion(U,Vector3(-dx,1.746,-dz).normalized()))

func place(v,p,g):
	street_mat=ShaderMaterial.new()
	street_mat.shader=Shader.new()
	street_mat.shader.code=FileAccess.get_file_as_string("res://city_paint.gdshader")
	street_mat.set_shader_parameter("chips",g.zone.clouds.get_shader_parameter("cloudbank"))
	var garden=[]
	var feeds={}
	var labels=0
	var mass=StaticBody3D.new()
	mass.name="Castings"
	mass.set_meta("surface","metal")
	p.add_child(mass)
	for row in v.curb:
		var tag=row[0]
		var pt=row[1]
		var q=row[2]
		var k=row[3]
		var a=q*PI*.5
		var col=k%4
		var base=Vector3(pt.x,v.spot(pt).y,pt.y)
		var rot=Basis(U,a)
		var head=rot.z
		var span=rot.x
		var pose=Transform3D(rot,base)
		if tag=="tree":pose.basis=rising(v,pt)*rot
		var shape=MODEL[tag]
		var mesh=template(p,tag,col)
		var node=MeshInstance3D.new()
		node.mesh=mesh
		node.material_override=street_mat
		node.name=tag
		node.transform=pose
		node.visibility_range_end=shape[4]
		node.visibility_range_end_margin=5.41
		if tag=="tree":node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.add_child(node)
		if shape[3]=="metal":
			var owner=mass.create_shape_owner(mass)
			var box=BoxShape3D.new()
			box.size=Vector3(shape[0],shape[1]+.113,shape[2])
			mass.shape_owner_add_shape(owner,box)
			mass.shape_owner_set_transform(owner,Transform3D(rot,base+U*(shape[1]*.5-.039)))
		elif shape[3]!="":
			p.block(base+U*(shape[1]*.5-.028),Vector3(shape[0],shape[1]+.111,shape[2]),shape[3],rot)
		match tag:
			"bench":preload("res://seat_map.gd").planks(p,pose,col,"street")
			"post":
				var tip=base+head*2.14+U*7.681
				p.lamp_head(tip,a-PI*.5,1.018,"efd4ac" if k%3 else "dfe5e7",5.11 if k%5<3 else .0,15.36)
				var id=Vector2i(q,roundi((pt.x if q%2 else pt.y)*10.))
				if not feeds.has(id):feeds[id]=[]
				feeds[id].append(base+U*6.326)
			"planter":
				for i in 2:
					var pivot=base+span*(i-.5)*.912+U*.325
					g.region.grove.add_pose(garden,pivot,k*.857+i,.784+.16*((i+k)%3))
			"signal":
				var street_no=posmod(roundi((pt.x if q%2 else pt.y)/64.)+v.index,STREET.size())
				var board=base+U*2.816+head*.097
				p.sign_text(STREET[street_no],board,.201,"e3dfc6",a)
				p.sign_text(STREET[street_no],board-head*.194,.201,"e3dfc6",a+PI)
				labels+=2
			"canopy":
				# The front and one end are open. Keep the sidewalk flowing.
				p.block(pose*Vector3(.0,1.31,-.773),Vector3(5.34,2.79,.107),"metal",rot)
				p.block(pose*Vector3(-2.582,1.31,.0),Vector3(.106,2.79,1.56),"metal",rot)
				p.block(pose*Vector3(-.783,.236,-.367),Vector3(2.879,.557,.596),"wood",rot)
				p.block(pose*Vector3(-.783,.761,-.602),Vector3(2.828,.38,.082),"wood",rot)
				for j in [-1.,0.,1.]:
					preload("res://seat_map.gd").mark(p,pose*Vector3(-.783+.867*j,.511,-.357),head,"shelter")
				p.block(pose*Vector3(.0,2.684,.0),Vector3(5.47,.242,1.881),"metal",rot)
				p.block(pose*Vector3(2.543,1.31,-.107),Vector3(.081,2.71,.1),"metal",rot)
				var title=STOPS[(k+v.index)%STOPS.size()]
				p.sign_text(title,pose*Vector3(-.536,2.658,.98),.243,"ede7d7",a)
				p.sign_text(str(2+k%9)+"    "+str(12+k%14),pose*Vector3(1.459,1.991,-.634),.213,"394b50",a)
				if k%3:p.lamp(base+U*2.337+head*.091,"ecd7b3",5.76,1.677)
				labels+=2
	# The spans follow one curb. Interrupt at broad entrances instead of
	# routing a support wire through a room or over its emergency access.
	const Span=preload("res://city_lead.gd")
	for id in feeds:
		var pts=feeds[id]
		pts.sort_custom(func(a,b):return a.z<b.z if id.x%2 else a.x<b.x)
		for j in range(1,pts.size()):
			var d=pts[j-1].distance_to(pts[j])
			if d>72. or d<12.:continue
			Span.hang(p,pts[j-1],pts[j],.246+d*.0108)
	g.region.grove.batch(p,g.region.grove.Kind.SCRUB,garden,true)
	p.set_meta("street_triangles",counts)
	p.set_meta("street_labels",labels)
	return street_mat

func lantern(k):
	var base=[ZINC,PUTTY,STONE,Color("797873")][k]
	m.arc(-U*.12,.144,.077,U*7.743,base,12,true)
	m.arc(-U*.081,.187,.163,U*.782,SLATE,14,true)
	m.arc(U*.71,.158,.144,U*.398,PEARL,12,true)
	m.arc(U*1.121,.136,.128,U*.361,SLATE,12)
	m.strap(U*6.946,U*7.681+Z*1.927,.081,.081,SLATE)
	m.strap(U*6.585,U*7.487+Z*1.517,.042,.052,SLATE)
	m.strap(U*7.681+Z*1.857,U*7.681+Z*2.063,.071,.077,ZINC)
	m.box(U*6.322,Vector3(.231,.095,.278),RAIL)
	m.close_up=true
	var box=U*1.93+Z*.132
	m.box(box,Vector3(.18,.41,.131),ZINC)
	m.box(box+Z*.082,Vector3(.139,.327,.053),RAIL)
	m.sheet(box+Z*.112,X*.083,U*.063,CREAM)
	for y in [.287,.621,1.176,6.861]:m.arc(U*y,.179 if y<.7 else .149,.17 if y<.7 else .147,U*.053,ZINC,12)
	m.close_up=false

func direction(k):
	var tint=[AQUA,GREEN,SLATE,Color("405365")][k]
	m.arc(-U*.09,.056,.042,U*3.231,ZINC,10,true)
	m.arc(-U*.054,.091,.071,U*.460,SLATE,10,true)
	m.box(U*2.816,Vector3(1.784,.423,.162),tint)
	for side in [-1.,1.]:
		m.box(U*(2.816+.184*side),Vector3(1.743,.023,.169),PEARL)
		m.box(U*2.816+X*side*.847,Vector3(.024,.367,.169),PEARL)
	m.box(U*3.157,Vector3(.153,.076,.154),SLATE)

func tree_well(k):
	m.arc(-U*.116,.559,.617,U*.187,RAIL,12,true)
	m.arc(U*.063,.469,.461,U*.016,UMBER,12,true)
	m.close_up=true
	for i in 18:
		var r=Basis(U,i*TAU/18.)
		m.box(r.x*.526+U*.081,Vector3(.154,.024,.029),ZINC if (i+k)%6==2 else STONE,r)
	for s in [-1.,1.]:
		m.box(X*s*.391+U*.79,Vector3(.063,1.733,.067),UMBER)
		m.box(U*1.281+Z*.136*s,Vector3(.848,.062,.054),UMBER)
	m.close_up=false

func cycle_hoops(k):
	var tint=ZINC if k%2 else RAIL
	for side in [-1.,1.]:m.box(Z*.274*side+U*.054,Vector3(2.225,.108,.102),tint)
	for i in 5:
		var c=X*.49*(i-2)
		for j in [-1.,1.]:
			m.arc(c+Z*.272*j-U*.033,.032,.028,U*.625,tint,8)
		var a=c+U*.592+Z*.272
		for s in range(1,9):
			var b=c+U*(.592+.21*sin(PI*s/8.))+Z*.272*cos(PI*s/8.)
			m.strap(a,b,.05,.055,tint)
			a=b

func hydrant(k):
	var tint=[CRIMSON,RAIL,OXIDE,Color("85523c")][k]
	m.arc(-U*.074,.166,.158,U*.211,SLATE,12,true)
	m.arc(U*.128,.129,.121,U*.538,tint,12)
	m.arc(U*.649,.169,.159,U*.066,ZINC,12,true)
	m.arc(U*.712,.146,.073,U*.157,tint,12,true)
	m.arc(U*.86,.046,.04,U*.055,SLATE,6,true)
	for side in [-1.,1.]:
		m.arc(U*.474,.105,.095,X*.218*side,tint,10,true)
		m.arc(U*.474+X*.179*side,.117,.117,X*.039*side,SLATE,10,true)
		m.arc(U*.474+X*.222*side,.041,.042,X*.032*side,ZINC,6,true)
	m.close_up=true
	for j in 9:
		var r=Basis(U,j*TAU/9.)
		m.arc(U*.717+r.x*.136,.012,.013,U*.021,SLATE,6,true)
	m.close_up=false

func fence(k):
	var col=GREEN if k%2 else RAIL
	for x in [-1.527,.0,1.527]:
		m.box(X*x+U*.429,Vector3(.074,1.219,.076),col)
		m.box(X*x+U*.991,Vector3(.091,.084,.099),ZINC)
	for y in [.351,.963]:m.box(U*y,Vector3(3.125,.068,.058),col)
	for x in [-.768,.768]:
		for s in [-1.,1.]:m.strap(X*(x-.714)+U*(.673-.284*s),X*(x+.714)+U*(.673+.284*s),.036,.033,RAIL)
	m.close_up=true
	for i in [-1.,1.]:m.box(X*i*1.491+U*.817+Z*.032,Vector3(.159,.088,.043),CREAM)
	m.close_up=false

func mail(k):
	# Paired city newspaper boxes with hinged top lids and deep chutes.
	for s in [-1.,1.]:
		var tint=[GREEN,AQUA,CRIMSON,SLATE][posmod(k+int(s),4)]
		var pivot=X*s*.354
		m.box(pivot+U*.129,Vector3(.543,.411,.543),RAIL)
		m.box(pivot+U*.739,Vector3(.669,.941,.589),tint)
		m.box(pivot+U*1.231,Vector3(.668,.177,.621),tint,Basis(X,.145))
		m.box(pivot+U*1.328,Vector3(.69,.027,.671),ZINC,Basis(X,.145))
		m.box(pivot+U*1.142+Z*.312,Vector3(.51,.098,.041),Bits.BLACK)
		m.sheet(pivot+U*.796+Z*.31,X*.508,U*.384,PEARL)
		m.close_up=true
		for j in 6:
			m.sheet(pivot+U*(.919-j*.043)+Z*.32,X*(.351 if j%3 else .411),U*.024 if j else U*.048,tint)
		for j in [-1.,1.]:
			m.box(pivot+U*(.792+j*.31)+Z*.312,Vector3(.584,.024,.038),RAIL)
		m.close_up=false

func planter(k):
	var tint=STONE if k%2 else PUTTY
	m.box(U*.152,Vector3(1.823,.488,.807),tint)
	m.box(U*.379,Vector3(1.999,.155,.944),tint)
	m.box(U*.466,Vector3(1.811,.054,.82),UMBER)
	for j in [-1.,1.]:
		m.box(U*.478+Z*j*.448,Vector3(1.994,.082,.076),FOG)
		m.box(U*.478+X*j*.957,Vector3(.08,.081,.851),FOG)

func shelter(k):
	var tint=[GREEN,AQUA,RAIL,CRIMSON][k]
	m.box(U*(-.071),Vector3(5.519,.201,1.872),STONE)
	var back=-Z*.773+U*1.372
	m.box(back,Vector3(5.289,2.496,.092),tint)
	for j in 7:
		var strip=back+X*(j-3)*.721+Z*.058
		m.box(strip,Vector3(.68,2.237,.039),PUTTY if j%3==0 else ZINC)
		for side in [-1.,1.]:m.box(strip+U*side*1.003,Vector3(.688,.065,.052),CREAM)
	for j in [-1.,1.]:
		for x in [-2.572,2.532]:
			var c=X*x+Z*(j*.751 if x<.0 else (-.117 if j>0 else -.741))
			m.box(c+U*1.396,Vector3(.107,2.546,.104),tint)
			m.box(c+U*.222,Vector3(.139,.415,.144),RAIL)
	for i in 7:
		m.box(-X*2.582+Z*(i-3)*.196+U*1.361,Vector3(.068,2.314,.171),ZINC if i%3 else tint)
	var top=U*2.668
	m.box(top,Vector3(5.45,.267,1.834),tint)
	m.box(top+U*.174,Vector3(5.603,.116,1.968),FOG)
	m.box(top+Z*.921,Vector3(5.448,.46,.078),tint)
	for y in [.177,-.177]:
		m.box(top+Z*.966+U*y,Vector3(5.414,.024,.013),PEARL)
	m.box(top-U*.159+Z*.121,Vector3(2.88,.098,.243),RAIL)
	m.box(top-U*.213+Z*.123,Vector3(2.733,.02,.196),CREAM)
	# Seat, route card and a narrow neighbourhood diagram.
	var seat=-X*.783-Z*.367-U*.108
	for x in [-1.165,.0,1.165]:
		m.box(seat+X*x+U*.349,Vector3(.094,.494,.441),RAIL)
	for j in 4:m.box(seat+U*.581+Z*(j-1.5)*.123,Vector3(2.831,.077,.109),UMBER)
	for j in 3:m.box(seat+U*(.727+j*.125)-Z*.233,Vector3(2.819,.109,.043),UMBER,Basis(X,-.078))
	var info=back+X*1.459+Z*.102+U*.117
	m.box(info,Vector3(1.163,1.417,.063),RAIL)
	m.sheet(info+Z*.046,X*1.068,U*1.31,PEARL)
	m.close_up=true
	for j in 16:
		var row=info+U*(.281-.052*j)+Z*.049
		m.sheet(row-X*.339,X*.16,U*.022,AQUA)
		m.sheet(row+X*.112,X*(.361+.092*((k+j)%3)),U*.015,CRIMSON if j%4==1 else SLATE)
	for col in 2:
		var graph=back+X*(-1.94+col*.742)+Z*.101+U*.207
		m.sheet(graph,X*.529,U*.715,CREAM)
		m.sheet(graph+U*.277+Z*.004,X*.469,U*.111,tint)
		for j in 5:
			var q=graph+U*(.114-.082*j)+Z*.004
			m.sheet(q+X*.097,X*(.131+.021*(j%3)),U*.021,SLATE)
			m.sheet(q-X*.103,X*.071,U*.057,OXIDE)
	m.close_up=false
