extends RefCounted

# Keep the three original cuts at their existing survivor save indices.
const NAMES=["贴头寸发","碎短发","齐肩直发","低马尾","斜分短发","中分短发","齐耳波波","高发髻","单侧长辫","层次狼尾"]
static var cuts:Array[ArrayMesh]=[]
var surface=SurfaceTool.new()

static func attach(hair:Node3D):
	# The geometry is immutable. Only the dye belongs to the current actor.
	var dye=StandardMaterial3D.new()
	dye.vertex_color_use_as_albedo=true
	dye.roughness=.91
	dye.metallic_specular=.19
	dye.albedo_color=Color("50392e")
	for i in NAMES.size():
		if i>=cuts.size():cuts.append(new().build(i))
		var part=MeshInstance3D.new()
		part.name="Cut%d"%i
		part.mesh=cuts[i]
		part.set_surface_override_material(0,dye)
		part.visible=false
		hair.add_child(part)

static func tint(hair:Node3D,color:Color):
	var dye=hair.get_child(0).get_surface_override_material(0)
	dye.albedo_color=color

# Millimetres relative to watchcap's fitted skull centre, +Z towards the face.
# The socket offsets this centre by 18 mm, including on the narrower Mira rig.
func tri(a:Vector3,b:Vector3,c:Vector3,out:Vector3,value:float):
	var n=(c-a).cross(b-a)
	if n.length_squared()<.001:return
	var flip=n.dot(out)<0.
	surface.set_normal(-n.normalized() if flip else n.normalized())
	surface.set_color(Color(value,value,value))
	surface.add_vertex((a-Vector3(0,0,18))*.001)
	surface.add_vertex(((c if flip else b)-Vector3(0,0,18))*.001)
	surface.add_vertex(((b if flip else c)-Vector3(0,0,18))*.001)

func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,out:Vector3,value:float):
	tri(a,b,c,out,value)
	tri(a,c,d,out,value)

# A lock is a flattened, closed diamond with a raised ridge. Transport its
# width along the guide curve to avoid twists at the temple and nape.
func lock(guide:Array,width:Vector3,depth:float,tone:float):
	var path:Array[Vector3]=[]
	for p in guide:path.append(Vector3(p[0],p[1],p[2]))
	var prev=[]
	for j in path.size():
		var tangent=(path[mini(j+1,path.size()-1)]-path[maxi(j-1,0)]).normalized()
		width=width.slide(tangent).normalized()
		var across=width*float(guide[j][3])
		var ridge=tangent.cross(across)*depth
		var ring=[path[j]-across,path[j]+ridge,path[j]+across,path[j]-ridge]
		if j>0:
			for i in 4:
				var out=ring[i]+ring[i-1]-2.*path[j]+prev[i]+prev[i-1]-2.*path[j-1]
				var shade=[.75,.99,.84,.64][i]*tone
				if j==1:shade*=.9
				quad(prev[i-1],prev[i],ring[i],ring[i-1],out,shade)
		if j==0 or j==path.size()-1:
			quad(ring[0],ring[1],ring[2],ring[3],-tangent if j==0 else tangent,.55*tone)
		prev=ring

# Hairline from the widow's peak to the nape, with a notch above each ear.
const EDGE=[
	[0,160,115],[34,165,106],[61,152,86],[77,138,63],[86,100,36],
	[91,111,2],[93,117,-34],[85,80,-69],[72,66,-92],[37,62,-102],[0,58,-106]]
func crown(bulk:float,part:float):
	var rows=[]
	for i in 20:
		var p=EDGE[mini(i,20-i)]
		var t=TAU*i/20.
		var x=sin(t)
		var z=cos(t)
		var rim=Vector3(p[0] if i<=10 else -p[0],p[1],p[2])
		var fall=(1.-z)*.5
		var lift=bulk*(1.-.55*exp(-absf(x-part)*6.))
		var radial=Vector3(x,0,z)
		rows.append([
			rim-radial*22.+Vector3.UP*8.,
			rim+radial*bulk*.32,
			Vector3(94*x,181-51*fall,112*z-1)+radial*(bulk*.62+maxf(0.,-z)*absf(x)*17.),
			Vector3(84*x,205-24*fall+lift*.45,99*z-3)+radial*(bulk*.73+maxf(0.,-z)*(14.+absf(x)*14.)),
			Vector3(61*x,227-8*fall+lift,76*z-5)+radial*(bulk*.44+maxf(0.,-z)*11.),
			Vector3(33*x,236-2*fall+lift,42*z-7)])
	for i in 20:
		var a=rows[i-1]
		var b=rows[i]
		var value=[.81,.70,.84,.74,.88,.78,.73][i%7]
		for j in range(1,a.size()):
			var out=(a[j]+b[j])*.5-Vector3(0,141,0) if j>1 else Vector3.DOWN
			quad(a[j-1],a[j],b[j],b[j-1],out,value*[0.,.47,.8,.94,1.,.98][j])
		tri(a[-1],b[-1],Vector3(0,240+bulk,-9),Vector3.UP,value*.88)

func fringe(style:int):
	# Short jagged tips, a blunt edge, and a broken fringe respectively.
	for i in range(-4,5):
		var x=i*17
		var q=absf(i*.25)
		var drop=[0.,11.,4.,16.,3.,10.,5.,12.,2.][i+4]
		var y=153.-drop-19.*q*q
		if style==6:y=144.-drop*.19-11.*q*q
		if style==9:y=154.-drop-33.*q*q
		var bend=8.-2.*i if style==1 else 3.*i
		var z=122.-39.*q*q
		lock([[x*.61,228,53,10],[x*.83+4,207-9*q,99.-22*q*q,19],
			[x,175-12*q,z,17],[x+bend,y,z-4,8 if style==6 else 1]],
			Vector3.RIGHT,.61,.96-.05*(i%3))
	if style==1:
		for i in range(-3,4):
			var x=i*20
			var h=242.-2.*i*i
			lock([[x*.9,h-31.,-69,11],[x,h+2,-9,20],[x+9,h+9,41,16],
				[x+18,h-18,87+(i%2)*8,1]],Vector3.RIGHT,.78,.98)

func short_layers():
	for i in range(-5,6):
		var t=i*.304
		var x=sin(t)
		var z=-cos(t)
		var h=62.+53.*x*x+7.*(i%2)
		lock([[x*44,228,70*z,12],[x*80,201,105*z,23],[x*95,147,116*z,25],
			[x*86,h+28,112*z,17],[x*84+6,h,z*101,2]],Vector3(-z,0,x),.55,.98-.06*(i%3))

func curtains(long:bool):
	for s in [-1,1]:
		for j in 3:
			var d=j*18.
			lock([[s*(6+d*.45),227,49-d,9],[s*(25+d),232-d*.36,82-d,24],
				[s*(54+d),197-8*j,98-d,25],[s*(78+d*.53),145,81-d,19],
				[s*(85+d*.4),59+6*j if long else 99+7*j,64-d,1]],
				Vector3(1,0,-s*.55),.62,1.-.09*j)

func side_part():
	for j in 4:
		var d=j*13.
		lock([[-41,208,75-d,9],[-10,208+d*.44,106-d,24],[38,178+d,119-d,25],
			[70+d*.4,165+d*.33,92-d,21],[81+d*.5,123-d*.38,53-d,1]],
			Vector3.UP,.66,1.-j*.05)
	for j in 3:
		lock([[-36,205,66-j*17,11],[-65,194,81-j*19,22],[-85,156,62-j*18,17],
			[-89,103+j*8,41-j*17,2]],Vector3(1,0,1),.62,.88+j*.05)

func lengths(style:int):
	# Overlapping panels run around the head from ear to ear. The bob
	# turns in towards the jaw, while the wolf cut flares at the nape.
	for i in range(-7,8):
		var t=i*.293
		var x=sin(t)
		var z=-cos(t)
		var irregular=[3.,-6.,5.,-9.,0.][(i+7)%5]
		var y=-48.+irregular+absf(x)*17.
		var flare=1.
		if style==6:
			y=46.+irregular*.45-15.*absf(x)
			flare=.84
		if style==9:
			y=-47.+irregular*1.7+maxf(0.,z+.68)*107.
			flare=1.15
		lock([[x*53,216,75*z,20],[x*89,177,113*z,28],[x*101,113,z*125,27],
			[x*106,y+36,132*z-5,26],[x*104*flare,y,z*137*flare,11 if style!=9 else 2]],
			Vector3(-z,0,x),.72,.94+irregular*.009)
		if style==9:
			lock([[x*78,193,107*z,15],[x*102,136,133*z,24],[x*108,91,143*z,21],
				[x*125,59+irregular,156*z,1]],Vector3(-z,0,x),.6,.93)

func swept(high:bool):
	for s in [-1,1]:
		for j in 5:
			var d=j*15.
			lock([[s*(6+d),163-d*.45,108-d*.9,4],[s*(18+d),219-d,86-d*.77,21],
				[s*(26+d),244-d*1.45,1-d*.51,21],[s*(22+d*.65),217-d*1.23,-88,22],
				[s*9,185-d*.26 if high else 78-d*.29,-125,5]],
				Vector3(1,-s*.55,0),.53,.99-j*.044)
		lock([[s*78,166,49,8],[s*88,116,41,13],[s*81,68,45,1]],Vector3.BACK,.54,.87)

func ponytail():
	lock([[0,109,-92,38],[0,78,-140,33],[0,52,-164,23]],Vector3.RIGHT,1.,.69)
	for i in range(-2,3):
		var x=14*i
		lock([[x*.41,69,-153,14],[x,34,-185,26],[x+5,-34,-203+4*i*i,28],
			[x*.89+12,-92,-213+5*i*i,20],[x*.75+7,-133+(i%2)*15,-227+4*i*i,2]],
			Vector3.RIGHT,1.,.97-.035*i*i)

func bun():
	# Two off-axis coils and a tucked end above the occiput.
	for j in 2:
		var loop=[]
		for i in 12:
			var t=i*.58+j*PI
			loop.append([sin(t)*40,237+cos(t)*35+j*14,-101-j*26+sin(t*2)*10,30-i*.68])
		lock(loop,Vector3.BACK,.92,.9+.07*j)
	lock([[-32,217,-108,24],[2,239,-129,34],[29,263,-144,22],[56,282,-128,2]],
		Vector3.UP,.93,1.)

func braid():
	lock([[0,105,-91,44],[48,73,-123,39],[88,35,-124,27]],Vector3.RIGHT,.95,.77)
	# Three plaits weave over and under one another along the shoulder.
	for j in 3:
		var plait=[]
		for i in 17:
			var t=i*PI/3.+j*TAU/3.
			var r=15.-i*.47
			var x=71.+minf(12.,i)*6.
			plait.append([x+cos(t)*r,57-i*12,-129.+i*2.+sin(2.*t)*r*.82,r*1.26])
		lock(plait,Vector3.RIGHT,1.1,.98-j*.11)
	lock([[145,-115,-98,11],[148,-142,-95,21],[158,-176,-105,2]],Vector3.RIGHT,.87,.85)

func build(i:int)->ArrayMesh:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	crown([0.,10.,12.,6.,9.,15.,14.,7.,8.,12.][i],-.45 if i==4 else 0.)
	if i in [1,4,5]:short_layers()
	if i in [1,6,9]:fringe(i)
	if i in [2,5]:curtains(i==2)
	if i in [2,6,9]:lengths(i)
	if i in [3,7,8]:swept(i==7)
	match i:
		3:ponytail()
		4:side_part()
		7:bun()
		8:braid()
	surface.index()
	return surface.commit()
