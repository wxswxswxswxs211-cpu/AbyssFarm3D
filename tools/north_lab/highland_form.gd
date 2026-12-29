extends RefCounted

# The narrow survey still controls the asphalt, tyres and verges.
# This second index carries only long cuts and fills into the hillside.
# Absolute metres, x east and z south.
const SPAN=470.
const SHOULDER=15.
const VERGES={
	23:Vector2(-.011,.046),25:Vector2(.006,-.036),
	26:Vector2(-.013,-.055),27:Vector2(.009,.035),
	28:Vector2(.015,-.045),29:Vector2(.019,-.05),
	30:Vector2(-.011,-.016)
}

static func flank(p:Vector2,site:Array)->float:
	var k:int=site[4]
	# The original port and its tram approaches stay on their surveyed
	# plateau. Above the outer boulevard two suburbs climb low spurs.
	# Projection onto the main road and rail beds happens after this pass.
	if k==20:
		var bank=p-site[0]
		var depth=absf(bank.y)
		if depth<=151. or depth>425.:return site[2]
		var rise=maxf(0.,depth-155.)
		var end=smoothstep(-294.,-190.,bank.x)*(1.-smoothstep(263.,365.,bank.x))
		var ridge=(1.-smoothstep(290.,425.,depth))*end
		var swing=.67+.22*sin(bank.x*.017+bank.y*.008)+.22*cos(bank.x*.012)
		var grade=.085 if bank.y<0. else .057
		return site[2]+minf(rise,158.)*grade*ridge*swing*smoothstep(151.,184.,depth)
	if not VERGES.has(k):return site[2]
	var offset:Vector2=p-site[0]
	var edge=(offset.abs()-site[1]).max(Vector2.ZERO).length()
	if edge>=67.:return site[2]
	var d=offset.y
	if k==30:d-=offset.x*3./7.
	# Set the plot away from the drainage ditch. Old market streets and
	# fishing sheds have a gentler grade than the quarry and forest slopes.
	var beyond=signf(d)*maxf(absf(d)-12.,0.)
	var g:Vector2=VERGES[k]
	var bend=sin((offset.x+k*41.)*.026)+.45*cos(.039*offset.y)
	var trend=g.x*offset.x+g.y*beyond+.49*bend
	if k==30:trend=maxf(-2.48,trend)
	return site[2]+trend*smoothstep(9.,43.,absf(d))*(1.-smoothstep(0.,67.,edge))

static func cut(p:Vector2,h:float,road:Vector2,segments:Array)->float:
	if segments.is_empty():return h
	if road.x<=SHOULDER:return road.y
	var nearest=SPAN*SPAN
	var weight=0.
	var summit=0.
	for s in segments:
		var delta:Vector2=p-s[0]
		var m=clampf(delta.dot(s[1]),0.,s[2])
		var r2=(delta-s[1]*m).length_squared()
		if r2>=SPAN*SPAN:continue
		nearest=minf(nearest,r2)
		# Fade out both ends in the index's guard band. Taking a weighted
		# elevation keeps adjacent hairpin grades from forming a knife edge.
		var f=1.-r2/(SPAN*SPAN)
		var v=f/(r2+49.)
		var w=v*v
		summit+=w*(s[3]+m*s[4])
		weight+=w
	if weight==0.:return h
	var gap=sqrt(nearest)
	var grade=summit/weight
	if gap<74. and road.x<102.:
		grade=lerpf(road.y,grade,smoothstep(SHOULDER,74.,gap))
	var run=maxf(0.,gap-SHOULDER)
	var limit=run*(.245+.472*smoothstep(0.,244.,run))
	var residual=h-grade
	var shape=grade+residual*limit/sqrt(residual*residual+limit*limit+.001)
	return lerpf(shape,h,smoothstep(237.,SPAN,gap))

# A broken divide. The lower horn shelters a hanging bowl. North faces
# fall away sharply, southern spurs carry smaller oblique buttresses.
static func divide(p:Vector2,h:float,n:float)->float:
	var delta=p-Vector2(-3340.,-5770.)
	if delta.length_squared()>=640.*640.:return h
	var axis=Vector2(.89,.456)
	var u=delta.dot(axis)
	var v=axis.cross(delta)
	var run=delta.length()
	if run<15.:return 924.
	var trace=v+18.*sin(.009*u)+12.*sin(.0073*v+.003*u)
	var curving=u+.179*v-6.*sin(.015*v)
	var east=curving-231.
	var part=1.-smoothstep(5.,93.,absf(curving-143.))
	var along=absf(curving)*.713
	var escarp=absf(trace)*(.685+.121*smoothstep(-110.,14.,-v))
	var drop=sqrt(along*along+escarp*escarp+.04)
	var second=38.+Vector2(east*.61,(trace-11.)*.637).length()
	var fork=minf(drop,second)
	var strut=smoothstep(17.,160.,absf(v))
	var ledge=absf(sin(.026*curving+.008*v+.48*n))
	var ravine=part*(12.+9.*strut)+strut*(7.*ledge+4.*sin(.016*v))
	var y=924.-maxf(0.,fork-16.7+ravine+4.*n)*smoothstep(15.,34.,run)
	var radius=Vector2(u*.868,v).length()
	return lerpf(y,h,smoothstep(98.,545.,radius))

static func spur(p:Vector2,mid:Vector2,axis:Vector2,width:float,length:float)->float:
	var d=p-mid
	var along=d.dot(axis)
	if absf(along)>2.24*length or absf(d.cross(axis))>2.37*width:return 0.
	var side=d.cross(axis)+.123*width*sin(.0054*along)
	var r2=along*along/(length*length)+side*side/(width*width)
	if r2>=5.:return .0
	return exp(-r2)*(1.-smoothstep(3.2,5.,r2))

static func basins(p:Vector2,n:float)->float:
	# A low divide beside the railway, lee hills above the south orchards
	# and two wooded sandstone escarpments which recede toward the sea.
	var h=.0
	if p.y> -3050.:
		h+=61.*spur(p,Vector2(-1120,-1335),Vector2(.835,.55),315.,1030.)
		h+=39.*spur(p,Vector2(1203,-620),Vector2(.48,-.877),319.,885.)
		h+=67.*spur(p,Vector2(-3320,1390),Vector2(.23,.974),359.,1490.)
		h+=34.*spur(p,Vector2(-570.,1530),Vector2(.88,-.475),305.,1320.)
		h+=58.*spur(p,Vector2(2870.,2200.),Vector2(.76,-.65),473.,1240.)
		h+=52.*spur(p,Vector2(-1010.,4830.),Vector2(.965,.26),368.,1540.)
		h-=14.*spur(p,Vector2(-4180.,3360.),Vector2(1.,0.),390.,1310.)
		h*=smoothstep(-3050.,-2540.,p.y)
	if p.x>700.:
		var rise=95.*spur(p,Vector2(2840,-3370),Vector2(.91,.415),504.,1700.)
		rise+=52.*spur(p,Vector2(4680.,-1430.),Vector2(.82,-.572),330.,1610.)
		h+=rise*smoothstep(700.,1270.,p.x)
	return h*(1.+.119*n)
