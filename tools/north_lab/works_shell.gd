extends RefCounted

const CAST=preload("res://works_cast.gdshader")
const Y=Vector3.UP
const CONCRETE=Color("bab5aa")
const RUST=Color("993f36")
const ICE=Color("ddd6bd")
const PROFILE=[
	[6.1,31.24],[6.78,31.21],[7.,30.61],[14.,27.954],[24.,24.494],
	[35.,21.228],[47.,18.816],[60.,17.245],[69.,16.796],[77.,16.857],
	[84.,17.286],[89.,17.92],[94.1,18.88],[94.53,19.471],[95.75,19.433]]
const STACK=[
	[.0,5.805],[4.58,5.68],[4.94,5.146],[32.,4.641],[49.,4.113],[63.,3.956],
	[71.,3.61],[79.,3.439],[87.,3.24],[95.,3.053],[103.,2.819],[111.,2.684],
	[119.,2.42],[127.,2.295],[128.,2.683],[129.,2.616]]
const ROUND=[
	[.0,23.867],[12.,23.865],[20.,23.865],[26.,23.865],[27.,24.15],[28.,23.865],
	[32.,23.436],[36.,22.457],[40.,20.728],[44.,18.211],[48.,14.16],[50.,10.861],
	[51.8,6.4],[52.3,3.3],[52.49,.03]]
var st
var offset=0

func scatter(j,r):
	var bias=cos(TAU*j/r+.57)
	var crack=smoothstep(-.098,.96,bias)
	return crack*(.41+.52*absf(sin(j*17.167+2.45)))+.078*pow(absf(cos(j*3.217)),1.6)

func radial(i,n):
	return Vector3(sin(i*TAU/n),0.,cos(i*TAU/n))

func point(profile,k,j,n,rip):
	var base=profile[k]
	var pt=radial(j,n)*base[1]+Y*base[0]
	if rip==0:return pt
	var fracture=scatter(j%n,n)
	if rip==1:
		var factor=smoothstep(41.,96.,base[0])
		pt.y-=factor*fracture*27.
		pt+=radial(j,n)*fracture*factor*1.993*sin(75.61*(j%n))
	elif rip==2:
		var factor=smoothstep(9.,51.,base[0])
		var bias=cos(TAU*j/n+.57)
		var spike=1. if k>=10 else .48
		pt.y-=factor*(fracture*14.7+smoothstep(-.66,.42,bias)*11.57)
		pt+=radial(j,n)*factor*spike*(fracture*7.773+1.3)
	return pt

func segment(a,b,c,d,lc,rc,normal_,tone,wear):
	var u0=lc;var u1=rc
	var normal=normal_.normalized()
	for j in 4:
		var vertex=[a,b,c,d][j]
		var col=tone
		col.a=wear
		st.set_color(col);st.set_normal(normal)
		st.set_uv(Vector2(u0 if j==0 or j==3 else u1,vertex.y))
		st.add_vertex(vertex)
	for j in [0,3,1,1,3,2]:st.add_index(offset+j)
	offset+=4

func shell(p,at,profile,number,rip,title):
	offset=0;st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in number:
		var theta=radial(j+.5,number)
		var unit=TAU*profile[0][1]/number
		for k in profile.size()-1:
			var crown=profile[k][0]
			if rip==2 and k>6+floori(3.*scatter(j,number)) and theta.z-.38*theta.x>-.511:continue
			var angle=Vector2(profile[k][1]-profile[k+1][1],profile[k+1][0]-profile[k][0])
			var normal=theta*angle.y+Y*angle.x
			var a=point(profile,k,j,number,rip)
			var b=point(profile,k,j+1,number,rip)
			var c=point(profile,k+1,j+1,number,rip)
			var d=point(profile,k+1,j,number,rip)
			var shade=CONCRETE
			if profile==STACK and k>=6:shade=RUST if k%2==0 else ICE
			if profile==PROFILE and (k<2 or k>=12):shade=Color("66645e")
			if profile==ROUND and (k==3 or k==4):shade=Color("955143")
			var decay=smoothstep(.33,.91,crown/profile[-1][0]) if rip else .0
			var wear=decay*clampf(.412+scatter(j,number)*1.23,0.,1.)
			segment(a,b,c,d,unit*j,unit*(j+1),normal,shade,wear)
			if k==profile.size()-2 or (rip==2 and k==6+floori(3.*scatter(j,number))):
				segment(d,c,c-theta*.915,d-theta*.915,unit*j,unit*(j+1),Y,Color("797467"),wear)
	var draw=MeshInstance3D.new()
	draw.name=title
	var coat=ShaderMaterial.new()
	coat.shader=CAST;coat.set_shader_parameter("scorched",1. if rip else .126)
	draw.mesh=st.commit();draw.material_override=coat
	p.add_child(draw);draw.position=at
	st=null
	return draw

func gallery(p,at,radius,steel):
	for j in 18:
		var a=radial(j,18);var b=radial(j+1,18)
		p.strut(at+a*radius,at+b*radius,.362,steel)
		p.strut(at+a*radius,at+a*radius+Y*1.35,.084,steel)
		p.strut(at+a*radius+Y*1.35,at+b*radius+Y*1.35,.124,steel)
		p.strut(at+a*radius,at+a*(radius-1.9)-Y*1.69,.148,steel)

func drum(p,at,chipped,base,metal):
	var n=46
	var shell_=shell(p,at,PROFILE,n,1 if chipped else 0,"CoolingShell")
	# A shallow solid skirt supports the tower, with open V piers above.
	p.tube(at+Y*.85,32.147,2.218,base,true)
	p.tube(at+Y*1.996,32.362,.224,metal)
	p.drum_body(at+Y*4.298,30.177,5.28,Basis.IDENTITY)
	p.drum_body(at+Y*25.,21.,40.,Basis.IDENTITY)
	for j in n:
		var a=radial(j,n)
		var b=radial(j+1,n)
		p.strut(at+a*31.32+Y*1.94,at+b*30.874+Y*6.36,.642,base)
		p.strut(at+b*31.32+Y*1.94,at+a*30.874+Y*6.36,.642,base)
		if chipped and scatter(j,n)>.69:
			var v=point(PROFILE,14,j,n,1)
			for k in 3:
				var pos=at+v+(b-a)*k*3.48
				p.strut(pos-Y*.836,pos+Y*(1.39+k*.76)+a*sin(j)*1.1,.087,metal)
	return shell_

func stack(p,at,metal,base):
	shell(p,at,STACK,18,0,"StripeStack")
	p.drum_body(at+Y*23.,5.496,47.,Basis.IDENTITY)
	for y in [34.,62.,95.,125.]:
		gallery(p,at+Y*y,6.56-y*.019,metal)
	for i in [-1.,1.]:p.strut(at+Vector3(.426*i,.0,5.854),at+Vector3(.426*i,127.7,2.571),.117,metal)
	for j in 122:
		var x=at+Vector3(.0,.94+j*1.039,5.865-j*.02672)
		p.strut(x-Vector3.RIGHT*.441,x+Vector3.RIGHT*.441,.073,metal)
	for j in 3:
		var tip=at+Y*129.+radial(j,3)*2.33
		p.strut(tip,tip+Y*1.07,.242,metal)
		p.box(tip+Y*1.123,Vector3(.547,.585,.547),base)
