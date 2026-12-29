extends RefCounted
# Coordinates are east and south of the lip. A contiguous watershed is
# sampled by the same lattice for the visible land and the terrain body.
const ORIGIN=Vector3(-2900.,174.,-3960.)
const BOUNDS=Rect2(-3100.,-4060.,400.,290.)
const EAST=Vector2(-2900.,-3960.)
const HUT=Vector3(61.,104.8,-26.)
const SHELF=Rect2(48.,-40.,28.,25.)
# x, y above pool, z. The first and last turns have wider sitting shelves.
const WALK=[
	Vector3(50.,3.46,86.),Vector3(57.,5.67,98.5),Vector3(67.,9.43,107.),
	Vector3(78.,14.16,123.),Vector3(84.,15.28,126.),Vector3(90.,16.79,119.),
	Vector3(86.,21.21,102.),Vector3(76.,26.467,87.),Vector3(70.,31.63,69.),
	Vector3(70.5,36.28,52.),Vector3(76.,40.89,40.),Vector3(81.,41.94,35.),
	Vector3(90.,42.25,35.),Vector3(98.,46.27,45.),Vector3(103.,51.22,64.),
	Vector3(111.,56.185,84.),Vector3(114.,61.8,104.),Vector3(121.,65.,115.),
	Vector3(130.,65.5,115.),Vector3(139.,68.733,104.),Vector3(144.5,73.16,87.),
	Vector3(141.,78.1,68.),Vector3(146.,82.82,48.),Vector3(140.,88.13,28.),
	Vector3(126.,93.22,11.),Vector3(116.,97.,-2.),Vector3(101.,101.12,-10.),
	Vector3(83.,103.91,-17.),Vector3(69.,104.8,-17.),Vector3(61.,104.8,-17.),
	Vector3(49.,104.8,-17.),Vector3(40.5,103.78,-14.5),Vector3(31.,102.19,-9.),
	Vector3(26.75,101.38,-5.25)
]

static func xz(q):
	return Vector2(q.x,q.z)

static func path(a:Vector2,signed_distance:=false):
	if a.x<3. or a.x>180. or a.y< -46. or a.y>150.:return Vector2(26.,0.)
	var best=676.
	var h=.0
	var sign_=1.
	var prev=WALK[0]
	for i in range(1,WALK.size()):
		var pt=WALK[i]
		if a.x>=minf(pt.x,prev.x)-26. and a.x<=maxf(pt.x,prev.x)+26. and a.y>=minf(prev.z,pt.z)-26. and a.y<=maxf(prev.z,pt.z)+26.:
			var line=xz(pt)-xz(prev)
			var here=a-xz(prev)
			var f=clampf(here.dot(line)/line.length_squared(),0.,1.)
			var delta=here-line*f
			var sq=delta.length_squared()
			if sq<best:
				best=sq
				h=lerpf(prev.y,pt.y,f)
				sign_=1. if line.cross(here)>=0. else -1.
		prev=pt
	return Vector2(sqrt(best)*(sign_ if signed_distance else 1.),h)

static func weight(a):
	return (1.-smoothstep(158.,197.,absf(a.x)))*smoothstep(-96.,-54.,a.y)*(1.-smoothstep(141.,186.,a.y))

static func reserve(x,z):
	var a=Vector2(x,z)-EAST
	if not BOUNDS.has_point(Vector2(x,z)):return false
	return SHELF.grow(6.).has_point(a) or path(a).x<5.2 or (a.y>-16. and a.y<74. and absf(a.x)<57.) or (a.x<84. and a.x>51. and a.y>19. and a.y<43.)

# Strata are carved in height, not scattered primitives. Matching seams on
# adjacent waterside buttresses and shoulders bend towards the same fault.
static func shelf(h,c):
	var bias=c*.11+2.96*sin(c*.056)+sin(c*.148)*.85
	var phase=(h+bias+2.115*sin(h*.13+c*.034))/12.741
	var band=(phase-floorf(phase))
	var wear=.65*smoothstep(.226,.354,band)+.35*smoothstep(.56,.838,band)
	return h+(7.49+1.21*sin(c*.182))*(wear-band)

static func grade(x:float,z:float,old:float,edge:float,water:float)->float:
	var u=x-ORIGIN.x;var v=z-ORIGIN.z
	var a=Vector2(u,v)
	var w=weight(a)
	if w<=0.:return old
	var e=absf(u)
	var ridge=water-ORIGIN.y
	var joint=sin(u*.109+v*.132)*1.87+sin(u*.337+v*.105)*.77+cos(u*.59-v*.318)*.371
	var broken=sin(v*.16-u*.087)*1.45+cos(u*.184+v*.086)*2.33+sin(v*.336+.3*u)
	var spur=sin(u*.079+v*.038)*.56+sin(v*.103-u*.056)*.31+cos(v*.049+u*.226)*.13
	var width=clampf(edge,0.,70.)
	var foot=old-ORIGIN.y
	if v>0.:
		# The lip drops through a narrow notch. The outer benches make
		# a scalloped amphitheatre that widens into the downstream valley.
		var toe=9.34+sin(u*.41)*.642
		var neck=smoothstep(15.,39.,e)
		var split=1.-smoothstep(1.41,4.5,absf(u-4.285-.548*sin(v*.424)))
		var onset=neck*(4.5+3.815*sin(u*.237)+.628*sin(u*.615))+split*1.4
		var fan=neck*(6.3+4.12*sin(u*.403)+3.4*spur)
		var face=1.-smoothstep(.153+onset,toe+fan+onset*1.192+split*2.67,v)
		var crest=99.2+neck*(4.37+1.12*joint)+split*4.82
		var notch=crest*face-2.644
		var lobe=1.-smoothstep(28.,157.,v)
		var rim=edge+broken+spur*(5.+6.1*lobe)
		var wall=smoothstep(3.15,18.312,rim)*(.15+.18*lobe)
		wall+=smoothstep(14.,32.+4.21*spur,rim)*(.28+.054*lobe)
		wall+=smoothstep(33.,68.,rim)*(.57-.21*lobe)
		var summit=(97.+22.71*spur+6.66*sin(v*.117+u*.064))*(1.+.092*lobe)
		var loam=ridge+.174*width-.267+joint*smoothstep(.0,16.,width)
		var side=loam+summit*wall
		var crown=110.+25.*spur+broken*.72
		side=lerpf(side,crown,smoothstep(56.,118.,rim))
		if u>.0:
			# A spur on the right bank carries the switchbacks. Leave
			# the lower ledge facing the pool open to the sight line.
			var slope=clampf((u-51.)*.931+(69.-v)*.173+joint*1.25,.0,107.)
			var shoulder=ridge+3.3+slope*1.061+spur*6.38
			var crest_drop=smoothstep(.0,43.,v-7.53*spur)
			var headland=104.+8.5*spur+joint
			var ramp=lerpf(headland,shoulder,crest_drop)
			var promontory=1.-smoothstep(3.,17.,absf(v-.264*u-13.))
			ramp=lerpf(ramp,minf(40.,(u-42.)*1.33+joint*.65),promontory*(1.-smoothstep(68.,81.,u)))
			var shoulder_cut=smoothstep(116.,141.,u)
			ramp=lerpf(ramp,67.5+clampf((111.-v)*.221,-9.,25.)+spur*8.5+.35*broken,shoulder_cut)
			side=lerpf(loam,ramp,smoothstep(3.38,25.+4.*spur,rim))
			side=lerpf(side,loam,smoothstep(138.,169.,v)*.25)
		var wall_height=lerpf(foot,side,smoothstep(.18,5.5,edge))
		if e<66. and v<35.:
			var face_height=lerpf(foot,notch,smoothstep(.0,.043,face))
			var skirt=1.-smoothstep(45.,66.,e)
			wall_height=lerpf(wall_height,maxf(face_height,wall_height),skirt)
			if e<21.:wall_height=lerpf(face_height,wall_height,smoothstep(17.,21.,e))
		var ledge=shelf(wall_height,u+.23*v)+.47*joint
		var carve=smoothstep(1.,13.,wall_height-ridge)*(1.-.17*smoothstep(107.,131.,wall_height))
		foot=lerpf(wall_height,ledge,carve)
		if v>32. and edge<.1:foot=old-ORIGIN.y
	else:
		# Rough outcrops on the moor above the sill. Keep an intact
		# watercourse, including the shallow margins at its upper end.
		var mound=(13.8+18.63*(1.+spur)+broken+joint)*(1.-.91*smoothstep(-33.,.0,v))
		var top=ridge+.57+width*.117+smoothstep(7.3,79.,edge)*mound
		foot=lerpf(foot,top,smoothstep(1.3,12.5,edge))
		if absf(u-4.276)<4.6 and v> -8.:
			foot+=smoothstep(-8.,.0,v)*(1.-smoothstep(.34,4.22,absf(u-4.276)))*4.66
	if u>=4.:
		var route=path(a)
		var r=route.x
		var apron=(a-SHELF.get_center()).abs()-SHELF.size*.5
		var space=1.-smoothstep(.0,13.,maxf(apron.x,apron.y))
		var terrace=route.y+joint*.026
		# Keep a few metres almost level across the tread. Ease the cut
		# into a bank instead of forcing a vertical retaining wall.
		var room=1.-smoothstep(3.82,16.5+1.7*spur,r)
		foot=lerpf(foot,terrace,room)
		foot=lerpf(foot,HUT.y,space*(1.-smoothstep(1.,9.,maxf(apron.x,apron.y))*room))
		if v>12. and edge<5.:foot=lerpf(old-ORIGIN.y,foot,smoothstep(1.,5.,edge)*smoothstep(12.,23.,v)+(1.-smoothstep(12.,23.,v)))
	return lerpf(old,ORIGIN.y+foot,w)
