extends "res://motor_parts.gd"
# Folded metal lips, luggage felt, tie-downs, coolant plumbing and ribs.
# The estate's window is part of the moving rear hatch.
const LINER="37393a"
const GASKET="222628"
const PAD="474946"
const WARM="a37446"
var direction=1.
var start=0.
var length=0.
var high=0.
var low=0.
var floor_y=0.
var width=0.
var tailgate=false

func point(x,k,dy=0.):
	return Vector3(x,lerpf(high,low,k)+dy,(start+k*length)*direction)

func base_point(x,k,dy=0.):
	return Vector3(x,floor_y+dy,(start+k*length)*direction)

func strut(a,b,w,h,tint):
	var v=(b-a).normalized()
	var across=(Vector3.RIGHT if absf(v.x)<.65 else Vector3.UP)
	block((a+b)*.5,Vector3(w,h,a.distance_to(b)),tint,Basis.looking_at(v,across))

func walls(engine):
	var center=base_point(0.,.5)
	block(center,Vector3(width*2.+.13,.057,length+.043),GASKET if engine else PAD)
	for s in [-1.,1.]:
		var x=s*width
		var a=point(x,0.);var b=point(x,1.)
		var c=base_point(x,1.);var d=base_point(x,0.)
		quad(a,b,c,d,LINER);quad(a,d,c,b,LINER)
		strut(a,b,.048,.066,LINER)
		strut(a+Y*.018,b+Y*.018,.021,.057,GASKET)
		pipe([a-X*s*.017,a-X*s*.017+Y*.058+Z*direction*.048],.015,"8f8473")
		if not engine:
			for f in [.14,.87]:
				var h=base_point(x*.89,f,.047)
				pipe([h-Z*.042,h-Z*.042+Y*.042,h+Z*.042+Y*.042,h+Z*.042],.008,"838178")
	for k in [0.,1.]:
		var top=point(0.,k)
		if k==1. and tailgate:top.y=.543
		var depth=maxf(.02,top.y-floor_y)
		if k<.5 and tailgate:continue
		block(top-Y*depth*.5,Vector3(width*2.+.03,depth,.04),GASKET if k<.5 else LINER)
		block(top,Vector3(width*2.+.044,.034,.056),GASKET)
		if k==1.:
			block(top-Y*.022-Z*.028*direction,Vector3(.168,.051,.05),STEEL)
			block(top-Y*.01-Z*.047*direction,Vector3(.077,.044,.023),BLACK)

func luggage():
	for i in 9:
		block(base_point((i-4)*width*.184,.5,.031),Vector3(.027,.008,length*.861),LINER)
	for s in [1.,-1.]:
		var pos=base_point(width*.85*s,.26,.073)
		block(pos,Vector3(.092,.084,.125),GASKET)
		block(pos+Y*.044,Vector3(.086,.012,.12),STEEL)
		block(pos+Y*.051,Vector3(.039,.008,.114),WARM)
	if tailgate:
		# A recessed parcel shelf and the split back of the bench extend
		# forwards under the roof instead of presenting a vertical wall.
		block(Vector3(0.,.973,1.295),Vector3(1.889,1.052,.012),GASKET)
		block(Vector3(0.,.518,1.79),Vector3(1.68,.035,.698),PAD)
		for s in [-1.,1.]:
			var back=Vector3(width*.47*s,.81,1.62)
			block(back,Vector3(.736,.575,.15),PAD,Basis(X,.134))
			for j in [-.139,.139]:can(back+Vector3(j,.307,-.034),Y,.015,.151,STEEL)
			block(back+Y*.411,Vector3(.358,.212,.14),LINER)
			for j in [-.283,-.198,.198,.283]:strut(back+Vector3(j,-.201,.055),back+Vector3(j,.221,.114),.011,.009,"625e56")
		block(Vector3(0.,.535,2.01),Vector3(1.51,.044,.31),GASKET)

func plumbing():
	for s in [-1.,1.]:
		var x=width*.842*s
		var a=point(x,.17,-.142)
		var b=point(x,.72,-.163)
		can(a,Vector3.UP,.076,.118,CAST)
		can(a+Y*.065,Y,.05,.026,BLACK)
		pipe([a,a*.56+b*.44+Y*.073,b,b-X*.142*s,b-X*.142*s-Z*.085*direction],.021,BLACK)
		can(b-X*.085*s,X,.024,.015,STEEL)
	pipe([point(-width*.85,.73,-.11),point(-width*.75,.85,-.095),point(-width*.62,.87,-.09)],.011,"9b4c37")

func bracing():
	for s in [-1.,1.]:
		var edge=width*.896*s
		var h0=point(edge,0.,-.047)
		var h1=point(edge,1.,-.047)
		strut(h0,h1,.031,.042,"565954")
		can(h0,X,.034,.104,STEEL)
		if not tailgate:
			strut(point(width*.856*s,.084,-.067),point(.049*s,.786,-.062),.026,.036,"5f615b")
			strut(point(edge,.172,-.053),point(edge,.656,-.053),.032,.047,CAST)
	var latch=point(0.,.904,-.04)
	block(latch,Vector3(.146,.032,.077),CAST)
	pipe([latch-X*.036,latch-X*.036-Y*.042,latch+X*.036-Y*.042,latch+X*.036],.01,ALLOY)
	if tailgate:
		block(Vector3(0.,.69,2.138),Vector3(1.626,.282,.058),LINER)
		block(Vector3(0.,.726,2.097),Vector3(.251,.046,.051),GASKET)

func build(zone,id,end,cut):
	var engine=end==(1 if id=="quay_porsche" else 0)
	tailgate=end==1 and id=="car"
	direction=1. if end else -1.
	width=cut[0]
	start=cut[1]
	length=cut[3]-start
	if not engine:
		if tailgate:length=.414
		elif id=="quay_renault":length-=.094
		elif id=="quay_bmw":length-=.076
	high=cut[2]-.052
	low=cut[6]-.06
	floor_y=maxf(.266,minf(low-.186,.407))
	if not engine:floor_y=.504 if tailgate else .553 if id=="quay_renault" else .618 if id=="quay_bmw" else floor_y
	var bits=[]
	begin()
	walls(engine)
	if engine:
		plumbing()
		var size=clampf(minf(width/.716,length/.983),.48,.93)
		var key={"car":"motor_block","quay_renault":"motor_block","quay_bmw":"v8","quay_porsche":"v6"}[id]
		var center=base_point(0.,.396,.273*size+.028)
		bits.append([key,center,size,0. if end==0 else PI])
		bits.append(["motor_rad",base_point(0.,.877,.213*size+.025),size*.945,0.])
		bits.append(["battery",base_point(width*.725,.574,.134),size*.71,PI*.5])
		bits.append(["reservoir",base_point(-width*.73,.503,.127),size*.76,-PI*.5])
		bits.append(["plugs",base_point(-width*.36,.26,.462*size+.021),size*.64,.0])
	else:luggage()
	finish(zone,"steel",.85)
	var fixed=mesh
	mesh=ArrayMesh.new();begin()
	bracing()
	finish(zone,"steel",.78)
	return [fixed,mesh,bits]
