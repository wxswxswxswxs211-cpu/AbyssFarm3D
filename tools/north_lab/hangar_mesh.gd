extends "res://field_mesh.gd"
# Museum pieces brought out of storage. Y follows the spine of the object,
# -Z is the top. Hands and attachment meshes use the same local frame.
const STEEL="575e64"
const OX="313538"
const POLISH="a4aaae"
const GRIP="292b2c"
const VOID="12171a"
const BRASS="b79b69"
const SLATE="485058"
const FERN="687052"
const STOCK=["eagle","awm","barrett","e_mag","a_mag","b_mag","e_box","a_box","b_box","quiet_e","quiet_a","quiet_b"]

# A continuous side profile, with a chamfer on each cheek. Outline in
# longitudinal coordinates. A recessed face uses its own smaller profile.
func panel(profile,w,col,tile=METAL,dx=0.):
	var centre=Vector3.ZERO
	var rim=[]
	for v in profile:
		var p=Vector3(dx,v[0],v[1])
		rim.append(p);centre+=p
	centre/=rim.size()
	var side=X*w*.5
	for i in rim.size():
		var a=rim[i-1];var b=rim[i]
		quad(a-side,b-side,b+side,a+side,(a+b)*.5-centre,col,tile)
		for s in [-1.,1.]:
			facet(centre+side*s,a+side*s,b+side*s,Vector2(.5,.5),Vector2(.09,.05),Vector2(.95,.99),X*s,Color(col),tile)

# Flat-sided octagonal extrusion. Preserve streaks along the long axis.
func rail(y0,y1,z,w,d,cut,col,tile=METAL,dx=0.):
	var a=w*.5;var b=d*.5
	var ring=[]
	for p in [[-a+cut,-b],[a-cut,-b],[a,-b+cut],[a,b-cut],[a-cut,b],[-a+cut,b],[-a,b-cut],[-a,-b+cut]]:
		ring.append(Vector3(dx+p[0],0.,z+p[1]))
	var center=Vector3(dx,0.,z)
	for i in ring.size():
		var m=ring[i-1];var n=ring[i]
		quad(m+Y*y0,n+Y*y0,n+Y*y1,m+Y*y1,(m+n)*.5-center,col,tile)
		for end in [y0,y1]:
			facet(m+Y*end,n+Y*end,center+Y*end,Vector2.ZERO,Vector2.RIGHT,Vector2(.5,.98),Y if end==y1 else -Y,Color(col),tile)

func bar(a,b,r,col,tile=METAL):
	block((a+b)*.5,Vector3(r,a.distance_to(b),r),col,tile,Basis(Quaternion(Y,a.direction_to(b))))

func stud(y,z,width,r=3.,color=POLISH):
	shaft(Vector3(-width*.5,y,z),Vector3(width*.5,y,z),r,color,METAL,7)
	shaft(Vector3(-width*.5-.4,y,z),Vector3(width*.5+.4,y,z),r*.45,VOID,METAL,6)
