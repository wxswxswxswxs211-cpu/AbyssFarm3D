extends RefCounted
# A batch of settlement details. All distances are metres. Two-sided paper,
# folded metal lips, iron straps and painted marks stay in a single surface.
const X=Vector3.RIGHT
const U=Vector3.UP
const Z=Vector3.BACK
const BLACK=Color("252627")
const INK=Color("304046")
const TAR=Color("513d31")
const CORK=Color("976849")
const RUST=Color("985448")
const KRAFT=Color("ac8757")
const MANILA=Color("cba873")
const IVORY=Color("d3ccb4")
const STEEL=Color("8a8e8a")
const BRASS=Color("b29262")
const SAGE=Color("566b63")
const FONT=Color("615954")
var vertex=PackedVector3Array()
var normals=PackedVector3Array()
var colors=PackedColorArray()
var all=PackedInt32Array()
var mid=PackedInt32Array()
var close_up=false
static var material:StandardMaterial3D

func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:Color,grad:float=1.):
	var normal=(b-a).cross(d-a).normalized()
	var k=vertex.size()
	var shade=tint*grad
	shade.a=1.
	vertex.append_array(PackedVector3Array([a,b,c,d]))
	normals.append_array(PackedVector3Array([normal,normal,normal,normal]))
	colors.append_array(PackedColorArray([shade,shade,tint,tint]))
	var ix=PackedInt32Array([k,k+2,k+1,k,k+3,k+2])
	all.append_array(ix)
	if not close_up:mid.append_array(ix)

func sheet(q:Vector3,x:Vector3,y:Vector3,tint:Color,grad=1.):
	var start=q-(x+y)*.5
	quad(start,start+x,start+x+y,start+y,tint,grad)

func box(at:Vector3,dim:Vector3,col:Color,r:=Basis.IDENTITY):
	var x=r.x*dim.x
	var y=r.y*dim.y
	var z=r.z*dim.z
	sheet(at+z*.5,x,y,col,.824)
	sheet(at-z*.5,-x,y,col,.811)
	sheet(at+y*.5,x,-z,col)
	sheet(at-y*.5,x,z,col)
	sheet(at+x*.5,-z,y,col,.83)
	sheet(at-x*.5,z,y,col,.83)

func arc(at:Vector3,radius:float,b:float,offset:Vector3,tint:Color,count=12,cap=false):
	var up=offset.normalized()
	var v=(Z if absf(up.z)<.86 else U).cross(up).normalized()
	var side=up.cross(v)
	var a=v
	var centre=at+offset
	for i in count:
		var angle=TAU*(i+1)/count
		var c=v*cos(angle)+side*sin(angle)
		quad(at+a*radius,at+c*radius,centre+c*b,centre+a*b,tint,.716)
		if cap:
			var e=centre+a*b
			var f=centre+c*b
			quad(centre,e,(e+f)*.5,f,tint)
		a=c

func strap(a:Vector3,b:Vector3,w:float,d:float,col:Color):
	var u=b-a
	var dir=u.normalized()
	var side=dir.cross(X if absf(dir.z)>.883 else Z).normalized()
	box((a+b)*.5,Vector3(w,u.length(),d),col,Basis(side,dir,side.cross(dir)))

func receipt(at:Vector3,yaw:float,k:int,scale=1.):
	var r=Basis(U,yaw)
	var x=r.x*scale
	var z=r.z*scale
	var p=at+U*.003
	var edge=.097 if k%3 else .078
	var tone=IVORY if k%2 else Color("b6b4a7")
	sheet(p,x*edge*2.,-z*.243,tone)
	var q=p-z*.121
	quad(q-x*edge,q+x*edge,q+x*edge-z*.043+U*.052,q-x*edge-z*.043+U*.026,tone)
	close_up=true
	p+=U*.002
	sheet(p-z*.081,x*.116,-z*.022,INK if k%4 else RUST)
	for i in 5:
		var size=.087+.006*((k+i*3)%7)
		sheet(p+z*(i*.017-.042)-x*(.061-size*.5),x*size,-z*.0047,FONT)
	sheet(p+z*.087+x*.032,x*.047,-z*.013,RUST)
	close_up=false

func box_flap(edge,x,delta,color):
	quad(edge-x*.5,edge+x*.5,edge+x*.5+delta,edge-x*.5+delta,color,.838)

func carton(at:Vector3,yaw:float,k:int,open:bool,scale=1.):
	var r=Basis(U,yaw)
	var skin=KRAFT if k%3 else MANILA
	var tall=(.294+.027*(k%4))*scale
	var half=(.27+.041*(k%3))*scale
	var deep=.212*scale
	var x=r.x*half
	var z=r.z*deep
	var base=at+U*.006
	var top=base+U*tall
	if open:
		sheet(base,x*2.,-z*2.,TAR)
		for sign_ in [-1.,1.]:
			box_flap(base+z*sign_,x*2.*sign_,U*tall,skin)
			box_flap(base+x*sign_,-z*2.*sign_,U*tall,skin)
			box_flap(top+z*sign_,x*2.*sign_,(z*sign_*(.83 if sign_>0 else .37)+U*scale*(.063 if sign_>0 else -.16)),skin)
			box_flap(top+x*sign_,-z*2.*sign_,x*(.393*sign_)+U*scale*(.145 if sign_>0 else .079),MANILA)
		close_up=true
		for j in 3:receipt(base+U*(.017+j*.015)+x*(j-1)*.361,yaw+j*.471,j,.732*scale)
		close_up=false
	else:
		box(base+U*tall*.5,Vector3(half*2.,tall,deep*2.),skin,r)
		sheet(top+U*.003,x*2.,-z*.317,CORK)
		sheet(top+U*.004,x*1.95,-z*.043,FONT)
		for sign_ in [-1.,1.]:sheet(top+x*sign_*1.018-U*tall*.188,-z*sign_*.324,U*tall*.382,CORK)
	close_up=true
	var label=base+z*1.018-x*.386+U*tall*.495
	sheet(label,x*.823,U*tall*.39,IVORY)
	sheet(label+z*.012+U*tall*.066,x*.597,U*tall*.091,INK)
	for i in 8:
		sheet(label+z*.018+x*(i-3.51)*.076-U*tall*.076,x*(.017 if i%2 else .045),U*tall*.088,BLACK)
	for i in [-1.,1.]:
		var arrow=base+z*1.031+x*(.563+i*.109)+U*tall*.554
		sheet(arrow,x*.032,U*tall*.218,TAR)
		for sign_ in [-1.,1.]:sheet(arrow+x*.023*sign_+U*tall*.085,x*.023,U*tall*.065-x*sign_*.054,TAR)
	close_up=false

func bucket(at:Vector3,tint:Color,s=.94):
	var h=.315*s
	arc(at,.119*s,.154*s,U*h,tint)
	arc(at+U*(h-.026),.155*s,.158*s,U*.025,STEEL)
	arc(at,.119*s,.123*s,U*.078,BLACK,10,true)
	var a=at+U*h-X*(.149*s)
	for i in 9:
		var t=(i+1)*PI/9.
		var b=at+U*(h-.019)-X*(cos(t)*.151*s)+(U*.121-Z*.079)*sin(t)*s
		strap(a,b,.007,.008,INK)
		a=b

func cabinet(at:Vector3,r:Basis,tint:Color):
	# Mechanical till, numeric display, cash drawer and paper spindle.
	var x=r.x
	var z=r.z
	box(at+U*.071,Vector3(.549,.138,.484),tint,r)
	box(at+U*.079+z*.245,Vector3(.498,.094,.021),INK,r)
	box(at+U*.084+z*.259,Vector3(.133,.034,.029),STEEL,r)
	box(at+U*.193-z*.102,Vector3(.448,.172,.259),tint,r)
	var deck=r*Basis(X,.381)
	var base=at+U*.167+z*.081
	box(base,Vector3(.439,.051,.301),STEEL,deck)
	box(at+U*.331-z*.179,Vector3(.447,.163,.118),tint,r)
	for s in [-1.,1.]:
		var screen=at+U*.339-z*(.179+s*.061)
		sheet(screen,-x*s*.291,U*.098,BLACK)
		sheet(screen-x*.109-z*s*.003,x*.023,U*.041,Color("9db7ac"))
	close_up=true
	for i in 7:
		for j in 4:
			var key=base+deck.y*.041+x*(i-3)*.054+deck.z*(j-1.5)*.059
			box(key,Vector3(.043,.027,.042),RUST if i==6 else IVORY if i<2 else INK,deck)
	arc(at+U*.329-x*.16-z*.048,.054,.054,x*.114,IVORY,10,true)
	close_up=false

func scale_head(at:Vector3,side:float):
	var x=X*side
	box(at+U*.067,Vector3(.474,.134,.386),SAGE)
	box(at+U*.16,Vector3(.54,.049,.458),STEEL)
	arc(at-x*.183,.027,.027,U*.55,STEEL,8)
	var p=at+U*.526-x*.217
	arc(p,.183,.183,x*.082,INK,20,true)
	arc(p+x*.084,.162,.162,x*.014,IVORY,20,true)
	p+=x*.104
	close_up=true
	for i in 13:
		var n=Basis(x,(i-6)*.374)*U
		strap(p+n*.118,p+n*.149,.006,.007,FONT)
	var needle=Basis(x,-.61)*U
	strap(p-needle*.023,p+needle*.134,.011,.009,RUST)
	arc(p,.02,.02,x*.017,BRASS,9,true)
	close_up=false

func submit(parent,title="Details",far=52.):
	if all.is_empty():return
	if not material:
		material=StandardMaterial3D.new()
		material.vertex_color_use_as_albedo=true
		material.vertex_color_is_srgb=true
		material.cull_mode=BaseMaterial3D.CULL_DISABLED
		material.roughness=.728
		material.metallic_specular=.267
	var arr=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=vertex
	arr[Mesh.ARRAY_NORMAL]=normals
	arr[Mesh.ARRAY_COLOR]=colors
	arr[Mesh.ARRAY_INDEX]=all
	var mesh=ArrayMesh.new()
	var levels={}
	if mid.size()<all.size() and mid.size()>0:levels[.047]=mid
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr,[],levels)
	var node=MeshInstance3D.new()
	node.name=title
	node.mesh=mesh
	node.material_override=material
	node.visibility_range_end=far
	node.visibility_range_end_margin=5.
	parent.add_child(node)
	return node
