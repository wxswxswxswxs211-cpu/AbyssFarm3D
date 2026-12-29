extends RefCounted
# Hydrology shared by terrain workers, animated surface, swimmers, cars,
# forage and fish. The spill is between two adjacent ten-metre terrain
# rows. The free fall between them is air, never a vertical swimming pool.
const RIDGE=preload("res://ridge_plan.gd")
const SOURCE=-4280.
const LIP=-3960.
const TOE=LIP+10.
const MOUTH=-2790.
const AXIS=-2900.
const UPPER=274.
const LOWER=174.
const LAKE=77.
const AREA=Rect2(-3380.,-4420.,946.,1770.)
const WET=Rect2(-3190.,SOURCE-17.,570.,MOUTH-SOURCE+34.)
const NONE=-10000.
const VIEW=Vector2(-2850.,-3874.)
const MEANDER=Vector2(-2929.,-3580.)
const SOUND=Vector3(AXIS,LOWER+2.,TOE+15.)

static func center(z:float)->float:
	var t=z-LIP
	var wave=sin(t*.014)*39.+sin(t*.005)*87.+sin(t*.022+1.105)*12.
	if t<0.:wave=sin(t*.019)*19.+sin(t*.007)*41.
	return AXIS+smoothstep(39.,235.,absf(t))*wave

static func halfwidth(z:float)->float:
	var t=z-LIP
	if t<=.0:
		return 17.6+28.*(1.-smoothstep(61.,131.,absf(z+4180.)))+sin(t*.042)*3.
	var pool=1.-smoothstep(19.,117.,t)
	var lake=1.-smoothstep(58.,191.,absf(z+2910.))
	return 18.1+19.*pool+48.*lake+3.2*sin(t*.034)+2.1*sin(t*.066)

static func level(z:float)->float:
	if z<=LIP:
		return UPPER+11.*smoothstep(0.,187.,LIP-z)
	var t=z-TOE
	return LOWER-2.*smoothstep(6.,131.,t)-16.*smoothstep(112.,319.,t)-9.*smoothstep(335.,480.,t)-29.*smoothstep(475.,711.,t)-41.*smoothstep(649.,933.,t)

static func water(x:float,z:float)->float:
	if not WET.has_point(Vector2(x,z)):return NONE
	if absf(x-center(z))>halfwidth(z)+18.:return NONE
	var edge=floorf(z*.1)*10.
	if z>LIP and z<TOE:return LOWER
	return lerpf(level(edge),level(edge+10.),(z-edge)*.1)

static func margin(x:float,z:float)->float:
	if not AREA.has_point(Vector2(x,z)):return 9000.
	return maxf(absf(x-center(z))-halfwidth(z),maxf(SOURCE-z,z-MOUTH))

static func bed(x:float,z:float,old:float,fleck:float)->float:
	var w=halfwidth(z)
	var u=x-center(z)
	var v=z-LIP
	var line=level(z)
	var end=maxf(SOURCE-z,z-MOUTH)
	var edge=maxf(absf(u)-w,end)
	if edge>=183.:return old
	# The pooling shelf and shallows are broad enough to walk in or
	# recover from a swim. A pair of shear walls confine the middle course.
	var cut=smoothstep(72.,132.,v)*(1.-smoothstep(521.,745.,v))
	var spine=.65+.21*sin(v*.033+signf(u)*1.61)+.14*cos(v*.065)+.13*fleck
	var rim=1.-smoothstep(215.,346.,absf(v))
	var bowl=1.-smoothstep(-.73*w,.0,edge)
	var h=-.31-bowl*2.97+minf(.0,edge*.01)+fleck*.24
	h+=maxf(0.,edge)*(.18+.025*sin(z*.09))
	h+=smoothstep(12.,68.+7.*sin(v*.17),edge)*cut*(38.+66.*spine)
	h+=smoothstep(14.,52.,edge)*rim*spine*21.
	# Side buttresses hide the edges of the lip above the plunge pool.
	if z>LIP:
		h+=smoothstep(5.,37.,edge)*(1.-smoothstep(3.,93.,v))*83.
	if edge>18.:
		h+=minf(19.,(edge-18.)*.48)*fleck
	var target=line+h
	var result=lerpf(target,old,smoothstep(48.+cut*19.,183.,edge))
	if RIDGE.BOUNDS.has_point(Vector2(x,z)):return RIDGE.grade(x,z,result,edge,line)
	return result

static func drift(p:Vector3)->Vector3:
	if water(p.x,p.z)==NONE:return Vector3.ZERO
	var z=p.z
	var gradient=(level(z-6.)-level(z+6.))/12. if absf(z-LIP)>8. else .15
	var factor=.09+minf(.63,gradient*3.5)
	var across=(center(z+4.)-center(z-4.))*.125
	return Vector3(across,0.,1.).normalized()*factor
