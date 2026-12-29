extends RefCounted
# Roadside sculpture. Elliptic cuts along a curve carve the bent neck and
# sweeping flight feathers. Faces keep their own normals; stone is triplanar.
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
var tool:SurfaceTool

func face(a,b,c,outer):
	var n=(c-a).cross(b-a)
	if n.length_squared()<.000000000001:return
	var reverse=n.dot(outer)<.0
	if reverse:n=-n
	tool.set_normal(n.normalized())
	tool.add_vertex(a)
	tool.add_vertex(c if reverse else b)
	tool.add_vertex(b if reverse else c)

func sculpt(path,axis,n=9):
	var last=[]
	for i in path.size():
		var row=path[i]
		var at=row[0]
		var next=path[mini(path.size()-1,i+1)][0]
		var prev=path[maxi(0,i-1)][0]
		var length=prev.direction_to(next)
		var f=length.cross(axis).normalized()
		var r=length.cross(f).normalized()
		var ring=[]
		for j in n:
			var a=TAU*j/n+(.087 if i%2 else .0)
			ring.append(at+f*row[1]*sin(a)+r*row[2]*cos(a))
		for j in n:
			if i>0:
				var toward=ring[j]+ring[j-1]-2.*at
				face(last[j],ring[j-1],ring[j],toward)
				face(last[j],last[j-1],ring[j-1],toward)
			else:face(at,ring[j-1],ring[j],-length)
			if i==path.size()-1:face(at,ring[j-1],ring[j],length)
		last=ring

func make(f,at,angle,scale_):
	tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(f.p.zone.surf("c5bfb3","limestone"))
	sculpt([[Vector3(.0,.823,-1.813),.016,.053],[Vector3(.0,1.037,-1.042),.151,.227],[Vector3(.0,1.114,-.35),.311,.417],[Vector3(.0,1.19,.091),.464,.446],[Vector3(.0,1.264,.493),.379,.318],[Vector3(.0,1.489,.739),.275,.182],[Vector3(.0,1.713,.73),.154,.158],[Vector3(.0,2.046,.559),.137,.134],[Vector3(.0,2.353,.446),.109,.106],[Vector3(.0,2.65,.551),.093,.098],[Vector3(.0,2.795,.799),.155,.147],[Vector3(.0,2.776,1.021),.121,.112],[Vector3(.0,2.687,1.262),.078,.069],[Vector3(.0,2.415,1.88),.004,.012]],X,10)
	for i in [-1.,1.]:
		var s=Vector3(i,1.,1.)
		sculpt([[s*Vector3(.769,.0,-.721),.246,.197],[s*Vector3(.41,.635,-.272),.227,.178],[s*Vector3(.179,1.072,-.04),.131,.102]],Z,7)
		var outer=Vector3(1.836,2.488+.313*i,-.089)
		sculpt([[s*Vector3(.177,1.268,.214),.227,.337],[s*Vector3(.695,1.671,.254),.178,.413],[s*Vector3(1.11,2.011+.139*i,.176),.13,.394],[s*outer,.085,.262],[s*(outer+Vector3(.782,.902,-.387)),.016,.048]],Z,7)
		for j in 8:
			var t=float(j)/7.
			var base=Vector3(.481+t*1.032,1.392+t*(1.083+.267*i),.082)
			var mid=base+Vector3(.54,.341*t-.153,.496*t-.76)
			var end=mid+Vector3(.278+.482*t,1.092*t-.522,.472*t-.718)
			sculpt([[s*base,.193,.171],[s*mid,.198-.074*t,.146],[s*end,.022,.017]],Z,6)
	tool.index()
	var m=MeshInstance3D.new()
	m.name="ReturnOfTheCranes";m.mesh=tool.commit();tool=null
	f.p.add_child(m)
	m.position=at
	m.rotation.y=angle
	m.scale=Vector3.ONE*scale_
