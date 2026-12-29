extends "res://timber_stock.gd"
# In-game surface modelling only. Local coordinates and pivot names are
# inherited from the existing two-hand animation.
const GUNMETAL="373d41"
const GREY="515659"
const DULL="24282b"

func notched_rail(a,b,z,w=24.51):
	rail(a,b,z+5.,w*.73,10.,1.87,DARK)
	var n=maxi(2,roundi((b-a)/11.8))
	var pitch=(b-a)/n
	for j in n:
		var at=a+j*pitch
		casing([[at,z,w,6.72,1.91],[at+pitch*.62,z,w,6.72,1.91]],LIP if j%2==0 else BLUE)

func banded_shaft(a,b,z,d,r,col,end,style="light"):
	var heavy=style in ["brake","long","beast"]
	var origin=Vector3(0.,0.,z)
	turned(origin,Y,[[a,d],[a+21.,d,col],[a+29.,d*.892,SLATE],
		[lerpf(a,b,.76),r+.42,col],[b-9.,r+.17,col],[b-8.1,r+.49,SLATE],[b-5.31,r+.49,DARK]],16)
	if style=="plain":
		crown(origin+Y*b,r+.44,end,col,SLATE,9.9)
		return
	var shroud=23.13 if style=="quiet" else r+5.57 if heavy else r+4.17
	var length_m=81. if heavy else 39.6 if style!="quiet" else minf(b-a-5.,274.)
	var y=b-length_m
	turned(origin,Y,[[y-14.,r-.45],[y-12.,r+2.71,BLUE],[y-4.,r+2.71,DARK],[y-3.,r+3.91,LIP,.131],
		[y+1.21,r+3.91,BLUE],[y+1.8,shroud-.63,DULL],[y+3.11,shroud,SLATE],
		[b-7.,shroud,col]],22)
	if style=="quiet":
		for offset in [6.,21.,length_m-26.,length_m-13.]:
			turned(origin,Y,[[y+offset-1.,shroud-.48],[y+offset,shroud+.81,LIP],[y+offset+4.,shroud+.81,BLUE],
				[y+offset+4.71,shroud-.36,DARK]],22)
	elif heavy:
		for at in [y+12.,y+46.]:
			receiver_tube(at,at+3.,z,shroud+.73,DULL,-1.,18)
		for side in [-1.,1.]:
			for at in [y+31.3,b-19.61]:
				cheek([[at-8.,z-8.61],[at+8.,z-7.21],[at+5.,z+7.11],[at-8.,z+8.31]],
					2.91,DULL,METAL,(shroud-.48)*side,.62)
				rail(at-5.,at+4.,z,1.93,12.33,.68,VOID,METAL,shroud*side)
	else:
		for i in 6:
			var rot=Basis(Y,i*TAU/6.)
			block(origin+rot*Vector3(shroud-.13,b-17.2,0.),Vector3(1.11,20.81,4.94),VOID,METAL,rot)
		for i in 3:receiver_tube(y+1.+i*3.,y+2.21+i*3.,z,shroud+.66,DARK,-1.,18)
	crown(origin+Y*b,shroud,end,col,STEEL,8.31)

func folding_legs(y,z,d,dir=1.):
	rail(y-19.,y+18.,z-11.,53.,39.,6.,BLUE)
	stud(y,z,71.4,8.1,DARK)
	for s in [-1.,1.]:
		var pivot=Vector3(31.2*s,y,z)
		var foot=Vector3(37.*s,y+d*dir,z+22.38)
		var along=pivot.direction_to(foot)
		shaft(pivot,foot,5.21,SLATE)
		shaft(pivot,pivot.lerp(foot,.163),9.37,OX,METAL,12,8.07)
		shaft(pivot.lerp(foot,.132),pivot.lerp(foot,.712),7.71,BLUE)
		shaft(pivot.lerp(foot,.689),pivot.lerp(foot,.747),8.43,LIP,METAL,11)
		coin(pivot+X*s*4.27,X*s,7.83,BLUE,GRIP,.82)
		shaft(foot-along*19.13,foot+along*4.11,9.71,DULL,HIDE,12,11.71)
		block(foot-Z*1.62,Vector3(23.,28.,8.),PAD,HIDE,Basis(X,dir*.34))

func stamped_cover(at,w,h,depth):
	# Fully curved upper pressing with a small return near the open edge.
	var z=h+depth
	return [at,[[.0,h],[w*.349,h+.67],[w*.648,h+2.61],[w*.864,h+6.07],[w*.978,h+10.43],
		[w,minf(h+15.31,z-6.43)],[w,z-5.46],[w*.971,z-2.87],[w*.934,z],[0.,z]]]

func eastern_body():
	var strip=key in ["ns_ak74","ns_aks74","ns_aks","ns_101"]
	var coat="3d454b" if strip else "373e41" if key!="ns_vaiga" else DARK
	var boot=17.4 if strip else 18.1
	cheek([[222.,-44.],[237.,-51.3],[379.,-51.4],[436.,-48.77],[465.,-51.],[475.,-42.21],
		[478.,-19.],[468.,-6.],[456.,-1.],[412.,-1.64],[386.,4.08],[279.,4.1],[255.,-.1],[229.,-4.73]],
		42.41,coat,METAL,.0,1.77)
	wrought([stamped_cover(223.4,boot,-55.12,19.62),stamped_cover(231.2,19.67,-65.,29.),
		stamped_cover(242.,20.7,-71.23,31.),stamped_cover(269.,21.11,-74.7,35.),
		stamped_cover(373.,21.,-74.3,33.),stamped_cover(389.,19.41,-71.4,29.),
		stamped_cover(427.,18.11,-68.81,25.),stamped_cover(454.,18.41,-66.,21.)],
		"42494d" if strip else "464845",METAL,.64)
	rail(221.,244.,-55.91,21.72,12.11,2.34,SLATE)
	rail(219.,222.,-55.86,18.,9.36,2.04,DARK)
	if not key=="ns_vaiga":
		for y in ([258.,312.,376.] if strip else [249.,304.,359.]):
			wrought([stamped_cover(y,21.11,-74.14,32.),stamped_cover(y+1.23,21.72,-75.87,35.1),
				stamped_cover(y+4.,21.72,-75.87,35.),stamped_cover(y+5.64,21.07,-74.35,32.3)],coat,METAL,.56)
	else:
		notched_rail(236.,383.,-78.26,24.)
	# Left optic base and right selector are intentionally asymmetric.
	cheek([[242.,-26.],[268.,-28.],[278.,-30.77],[312.,-30.],[323.,-33.11],[354.,-34.],
		[351.,-21.],[324.,-15.],[288.,-14.],[257.,-15.]],4.47,BLUE,METAL,22.57,1.1)
	rail(243.,351.21,-22.42,4.11,9.43,1.42,LIP,METAL,25.3)
	rail(246.,349.,-24.12,1.88,2.42,.83,DULL,METAL,27.13)
	cheek([[253.,-34.3],[275.,-37.11],[312.,-33.72],[368.,-34.],[418.,-39.],[426.,-35.73],
		[423.,-32.],[355.,-27.],[326.,-23.11],[276.,-21.63],[260.,-22.54]],2.4,LIP,METAL,-22.34,.84)
	rail(398.,425.,-38.,9.31,6.84,1.04,BLUE,METAL,-25.41)
	rail(291.,413.,-45.16,2.51,9.43,.84,VOID,METAL,-21.06)
	for i in 3:rail(405.,416.,-30.7+i*4.69,1.48,1.31,.34,DARK,METAL,-21.64)
	coin(Vector3(-23.68,269.,-29.),-X,6.13,LIP,DARK,.64)
	for s in [-1.,1.]:
		rail(244.,453.,-40.17,2.13,2.31,.53,DARK,METAL,s*21.16)
		cheek([[382.,-24.21],[430.07,-24.21],[439.,-21.],[440.,-16.],[432.,-13.83],[382.,-13.81],[379.,-19.]],
			1.91,BLUE,METAL,s*21.32,.61)
		rail(384.,436.,-19.23,1.77,7.14,1.42,DARK,METAL,s*21.65)
		for v in [[236.,-12.],[254.,-9.],[304.,-10.],[369.,-29.],[379.,-7.],[454.,-25.],[456.,-13.]]:
			if s<.0 and v[1]<-26.:continue
			pin(Vector3(21.18*s,v[0],v[1]),s,2.76,LIP,.0,false)
		type_line(key,Vector3(21.46*s,339.,-8.16),s,40.21,4.53,coat)
		if s>0.:mark(Vector3(21.36*s,409.,-31.12),s,46.36,4.31,21,coat)
	rail(378.,389.,2.7,21.,16.,3.,DARK)
	cheek([[374.,.0],[384.,.0],[390.,6.21],[387.,24.73],[380.,26.23],[381.,9.]],
		14.39,OX,METAL,.0,1.21)
	trigger_group(2.)

func east_timber(y,end,finish,highlight,kind,vents=3):
	var plain=kind==HIDE
	var h=end-y
	# Vary the palm swell independently of the slimmer upper cap.
	wrought([oval_row(y-9.,40.,-41.,-3.),oval_row(y+4.,49.31,-41.1,1.1),
		oval_row(y+h*.21,51.94,-44.6,4.32),oval_row(y+h*.55,51.71,-44.71,2.83),
		oval_row(end-11.,46.13,-45.,-1.43),oval_row(end,42.21,-41.,-4.31)],finish,kind,.62)
	wrought([oval_row(y+7.,32.,-71.,-49.31),oval_row(y+18.,41.,-74.,-47.6),
		oval_row(end-22.,41.71,-74.27,-48.61),oval_row(end-12.,34.67,-72.11,-48.16)],finish,kind,.54)
	for s in [-1.,1.]:
		var flank=24.33*s
		var h0=y+h*.21
		var h1=end-32.
		if not plain:
			cheek([[h0-12.,-22.],[h0+1.,-27.43],[h1,-28.73],[h1+14.,-24.67],
				[h1-4.41,-19.],[h0+39.,-15.41],[h0,-16.34]],3.81,highlight,kind,flank,1.17)
			cheek([[h0-6.,-20.71],[h0+9.,-25.17],[h1-3.,-26.51],[h1+6.,-24.12],
				[h1-7.31,-21.13],[h0+31.,-17.26],[h0+1.,-17.72]],1.76,finish,kind,s*25.91,.53)
		else:
			for j in 5:
				var at=lerpf(y+17.,end-18.,j*.25)
				rail(at-3.,at+3.,-21.,4.31,32.61,1.71,highlight,HIDE,s*23.11)
		for i in vents:
			var p=lerpf(y+13.,end-18.,(i+.5)/vents)
			cheek([[p-4.,-55.],[p+4.,-55.],[p+7.,-34.7],[p-7.,-35.]],6.71,finish,kind,17.42*s,1.41)
	for u in [y-6.,end-8.]:
		casing([[u,-21.,49.,44.,11.1],[u+1.74,-21.,51.11,48.,12.61],
			[u+9.31,-21.,50.41,47.,11.64],[u+10.14,-21.,49.,44.,10.07]],BLUE)
		receiver_tube(u+2.,u+8.,-58.,15.51,BLUE,-1.,15)
		rail(u+1.,u+9.,-46.,33.14,21.,3.01,BLUE)
	stud(end-4.,-59.,42.,3.62,LIP)

func visible_bolt(tip=326.,z=-50.,style="stem",coat=STEEL):
	begin()
	receiver_tube(tip-41.,tip+72.,z,11.34,coat,-1.,17)
	var outer=Vector3(-32.41,tip,z)
	if style=="cross":outer.x=-34.
	rail(tip-21.,tip+75.,z,13.41,9.61,3.71,coat,METAL,-16.63)
	shaft(Vector3(-12.,tip,z),outer,5.63,coat)
	if style=="stem":
		cheek([[tip-9.,z-4.],[tip+5.,z-4.],[tip+14.,z+1.61],[tip+4.,z+4.],[tip-12.,z+4.91]],
			15.74,coat,METAL,-35.71,1.74)
		rail(tip-9.,tip+4.,z-2.,4.14,6.31,1.21,OX,METAL,-43.)
	elif style=="ball" or style=="round":
		var p=Vector3(-53.,tip-8.,-19.)
		var r=11.43 if style=="ball" else 9.71
		shaft(outer+X*9.,p,5.21,coat,METAL,10,4.28)
		turned(p,-X,[[-11.,3.42],[-8.41,r*.71,coat],[-4.,r*.94,BLUE],[.0,r,BLUE],[4.7,r*.89,BLUE],
			[8.44,r*.71,BLUE],[10.1,r*.39,LIP],[10.1,.0,DARK]],14)
	else:
		turned(outer,-X,[[-8.,6.1],[1.,4.71,STEEL],[4.,7.09,LIP],[10.11,7.21,BLUE],
			[11.12,6.31,LIP],[11.12,.0,OX]],12)
	close_piece("Bolt")

func seated():
	if Book.mag(key):
		begin()
		magazine(Book.mag(key),true)
		close_piece("Mag1")

func east_family():
	var run=length_
	var short=key=="ns_aks"
	var drum=key=="ns_vaiga"
	var light=key=="ns_rpk"
	rear_group()
	eastern_body()
	var rear=418. if not short else 308.
	var last=576. if short else 685. if drum else 696. if light else 654. if key=="ns_akm" else 667.
	var collar=last+51. if not short else last+28.
	var front=collar if short else run-111. if key in ["ns_ak74","ns_101","ns_aks74"] else run-79.
	var tube=12.81 if drum else 11.47 if light else 9.91
	var cap="brake" if key in ["ns_ak74","ns_101","ns_aks74"] else "plain" if drum else "light"
	banded_shaft(436.,run,-39.,15.6,tube,DARK,9.23 if drum else 4.71,cap)
	receiver_tube(438.,collar+13.,-60.,10.62,DARK,-1.,18)
	rail(401.,477.,-60.4,34.,25.11,5.46,BLUE)
	rail(412.,474.,-73.81,23.43,6.93,1.37,LIP)
	if not short:
		for s in [-1.,1.]:
			pin(Vector3(s*17.19,436.,-63.),s,4.17,SLATE,.17)
	if drum:
		wrought([oval_row(469.,44.,-48.,2.8),oval_row(481.,51.,-50.,6.22),
			oval_row(633.,52.,-49.71,2.69),oval_row(last,42.,-40.,-1.78)],"353736",HIDE,.52)
		for s in [-1.,1.]:
			for i in 5:
				var y=494.+i*31.61
				rail(y,y+16.,-33.,3.63,5.39,.74,DULL,METAL,s*24.14)
				rail(y-6.,y+.83,-15.,3.66,21.37,1.47,"444644",HIDE,s*24.88)
	else:
		east_timber(472.,last,paint[0],paint[1],material_index,2 if short else 4 if light else 3)
	receiver_tube(collar-17.,collar+14.,-39.,15.81,BLUE)
	receiver_tube(collar-31.,collar+1.,-60.,12.84,BLUE)
	loop_bar([[collar-23.,-58.],[collar-6.,-58.],[collar+13.,-41.]],18.7,11.86,BLUE)
	if not drum:
		receiver_tube(last-17.,front+7.,-19.34,2.58,LIP)
		rail(last-9.,last+8.,-16.1,11.31,13.91,2.11,OX)
		rail(front-11.,front+7.,-23.1,11.18,12.6,1.87,OX)
	loop_eye(Vector3(18.,last-6.,-17.),.79,1.1)
	if light:folding_legs(front-37.,-19.,245.,-1.)
	notch(rear,front,-71.)
	close_piece("Main")
	visible_bolt(342.,-45.14,"stem",SLATE)
	seated()
