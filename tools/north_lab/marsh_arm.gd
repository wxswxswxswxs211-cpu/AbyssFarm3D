extends "res://field_arm.gd"

func fillet(lo,hi,z,w,rib_h):
	# Open daylight slots with a bead at the leading edge.
	var stride=roundi((hi-lo)/84.)
	stride=maxi(3,stride)
	var d=(hi-lo)/stride
	rail(lo,hi,z,w,3.69,1.,BLUE)
	for j in stride+1:
		var y=lo+j*d
		var a=10. if j>0 and j<stride else 4.
		cheek([[y-a,z+.76],[y+a,z+.76],[y+a+1.,z+rib_h],[y-a-1.,z+rib_h]],w*.83,OX,METAL,.0,.54)
	for k in 6:
		var y=lo+3.+k*2.89
		rail(y,y+1.11,z-1.92,w-.4,.82,.27,SLATE)
	var at=Vector3(0,hi-6.,z-4.)
	shaft(at+Z*.5,at+Z*3.,2.17,SLATE)
	turned(at,Y,[[-4.,.0],[-4.,2.4,"cf996a"],[-2.,2.62,"a85138"],[3.8,2.62,"843f2e"],[4.,.0,"8d4127"]],13)

func barrel_sleeve(a,b,x,z,r,bore):
	var origin=Vector3(x,0,z)
	turned(origin,Y,[[a,15.7],[a+2.17,16.57,GREY],[a+22.,16.42,SLATE],[a+24.1,15.93,LIP],
		[a+73.,15.71,BLUE],[a+86.,14.62,OX],[a+108.,14.62,BLUE],[a+119.,13.84,OX],
		[b-28.,r+.36,OX],[b-6.,r+.43,BLUE]],20)
	crown(origin+Y*b,r+.37,bore,BLUE,LIP,12.)
	turned(origin+Y*a,-Y,[[-2.,14.71],[.0,15.72,LIP],[.0,12.67,GREY],[-.57,11.56,SLATE],
		[-.24,10.64,STEEL],[-.21,bore*1.08,LIP],[-2.,bore,OX],[-26.,bore,VOID],[-26.,.0,DARK]],24)

func escutcheon(side,d,metal,big):
	var x=side*d
	var face="686960" if big else "57595b"
	cheek([[250.,-14.],[260.,-26.],[283.,-28.],[295.,-34.],
		[308.,-34.],[312.,-23.],[337.,-17.],[344.,-9.],[338.,2.],[320.,6.],
		[282.,4.],[269.,1.],[258.,-4.]],3.54,metal,METAL,x,1.)
	loop_bar([[256.,-16.],[262.,-23.],[283.,-25.],[296.,-31.],[305.,-31.],[310.,-20.],
		[331.,-15.],[340.,-8.],[336.,0.],[316.,3.],[280.,1.],[265.,-3.],[259.,-9.]],
		.74,1.1,face,METAL,x+side*1.74)
	for p in [[267.,-11.,3.11],[299.,-23.,3.71],[330.,-6.7,5.72]]:
		pin(Vector3(x+side*1.56,p[0],p[1]),side,p[2],LIP,.62+side)
	type_line(key,Vector3(x+side*1.96,296.,-12.12),side,51.61,6.91,"bab4a0")
	if big:
		for i in 4:
			var y=286.+i*6.
			var z=-6.+cos(i*PI)*.5
			cheek([[y,z],[y+2.5,z-2.5],[y+5.2,z],[y+2.5,z+2.08]],.43,"908b7b",METAL,x+side*1.88,.11)

func breech():
	var twin=family=="twin"
	var stack=key in ["ns_blaze","ns_blazes"]
	var bird=key in Book.MIXED
	var double_=stack or twin
	var w=51.11 if twin else 38.62
	var metal="74736f" if stack else "464a4c" if twin else "383d40"
	var short=cut=="short"
	var l=length_
	rear_group()
	# Standing breech, engraved sideplates and top lever stay on the stock.
	casing([[237.,-11.,30.,32.41,8.61],[259.,-17.,w-2.,53.,10.],[283.,-23.,w,64.,8.4],
		[309.,-25.,w,71.,7.11],[318.,-23.,w-1.,68.11,6.3]],metal)
	cheek([[283.,-32.],[309.,-35.],[340.,-21.],[367.,-12.],[368.,-2.],
		[351.,10.],[318.,16.],[287.,13.]],w-.13,metal,METAL,0.,4.72)
	rail(313.,321.,-39.,w+5.7,35.21,6.31,BLUE)
	for side in [-1.,1.]:
		escutcheon(side,w*.497,metal,double_)
		pin(Vector3((w*.51+2.57)*side,315.,-42.5),side,5.71,LIP,.24)
	cheek([[214.,-39.],[221.,-44.],[254.,-46.],[279.,-57.],[291.,-54.],
		[281.,-42.],[236.,-33.]],13.51,BLUE,METAL,-3.71,1.47)
	for i in 5:rail(223.+3.76*i,225.+3.76*i,-43.-.34*i,16.12,4.,.68,"545658",METAL,-4.11)
	coin(Vector3(0,287.,-55.),-Z,6.1,LIP,OX)
	cheek([[328.,-12.],[352.,-24.],[367.,-23.],[383.,-10.],[383.,14.],[374.,19.],[363.,14.],[339.,12.]],
		w*.596,metal,METAL,.0,2.37)
	rail(355.,377.,8.,18.56,7.31,1.63,OX)
	trigger_group(14.)
	if double_:
		cheek([[312.,13.],[318.,12.],[317.,22.],[326.,32.],[322.,32.],[313.,26.]],7.,LIP,METAL,3.51,1.18)
	close_piece("Main")
	begin()
	var a=320.
	for k in (2 if double_ else 1):
		var x=(k*2.-1.)*13.5 if twin else .0
		var z=-39.+(k*24. if stack else .0)
		barrel_sleeve(a,l,x,z,12.71 if bird else 10.62,9.61 if bird else 4.41)
	if twin:
		rail(359.,l-3.,-36.,6.1,12.64,1.62,BLUE)
	elif stack:rail(376.,l-3.,-27.,6.,8.72,1.42,OX)
	if bird:fillet(322.,l-16.,-59.,9.18,22.47 if twin else 12.26)
	elif Book.level(key)>0:
		rail(321.,479.,-55.84,17.41,8.21,2.1,OX)
		glass(353.,-11.72,.97)
	else:
		rail(337.,416.,-56.51,18.,9.24,3.44,BLUE)
		for side in [-1.,1.]:
			cheek([[361.,-58.],[367.,-70.5],[376.,-70.5],[389.,-60.]],6.37,OX,METAL,side*5.6,.74)
		receiver_tube(l-45.,l-13.,-39.,13.76,BLUE)
		cheek([[l-43.,-49.],[l-34.,-61.],[l-23.,-64.],[l-16.,-50.]],9.46,OX)
		shaft(Vector3(0,l-31.,-67.61),Vector3(0,l-26.,-67.61),2.37,BRASS)
		rail(l-35.,l-22.,-63.,4.41,9.76,.82,SLATE)
	var end=minf(l-51.,632. if not twin else 604.)
	var swell=56.12 if twin else 43.21 if stack else 39.8
	var h=20.31 if stack else 7.24 if twin else 5.46
	timber_band(391.,-17.,swell-2.21,37.+h,22.,BLUE)
	wrought([oval_row(382.,swell*.78,-24.21,h-4.1),oval_row(401.,swell,-28.61,h+3.6),
		oval_row(421.,swell+1.,-32.41,h+4.71),oval_row(end-46.,swell*.88,-31.,h-3.71),
		oval_row(end-13.,swell*.74,-29.,h-9.83),oval_row(end,swell*.41,-27.,h-20.)],paint[0],GRAIN,.65)
	for s in [-1.,1.]:
		cheek([[402.,-12.],[423.,-18.],[end-44.,-21.],[end-23.,-17.],[end-54.,-13.],
			[431.,-2.]],3.69,paint[1],WEB,s*(swell*.463),.97)
	coin(Vector3(0,423.,h+4.24),Z,5.7,SLATE,BLUE)
	loop_eye(Vector3(0,end-53.,h-5.2),.77,.12)
	close_piece("Barrel")

func marsh():
	var gas=family=="gas"
	var sport=key=="ns_trumpet"
	var short=cut=="short"
	var l=length_
	var end=623. if sport else 681. if gas else 646.
	var barrel=9.08 if sport else 12.51
	var tube=8.72 if sport else 13.88
	var toe=-16.41 if sport else -9.
	var cap=l-90. if sport else l-43. if gas else minf(l-54.,810.)
	var half=18. if sport else 22.36
	var metal="424748" if sport else "30363a" if short else "3d4244"
	var base=250. if short else 268.
	if short:
		slab_handle(GRIP,HIDE,1.)
		cheek([[198.,-33.],[206.,-45.],[225.,-47.],[266.,-44.],[285.,-39.],
			[304.,8.],[245.,26.],[231.,16.],[222.,-9.]],42.,paint[0],HIDE,0.,5.71)
		for j in 4:rail(204.+6.4*j,207.+6.4*j,-28.,44.,19.41,3.,paint[1],HIDE)
		loop_eye(Vector3(.0,227.,-7.),.88,-.41)
	else:rear_group()
	casing([[base,-24.,half*1.91,35.8,7.41],[base+27.,-22.,half*2.,62.8,10.1],
		[335.,-22.,half*2.,74.31,11.4],[433.,-23.16,half*2.,69.51,7.6],
		[453.,-22.13,half*1.86,63.4,8.31]],metal)
	receiver_tube(314.,461.,-45.,15.,BLUE)
	for s in [-1.,1.]:
		var x=s*half
		cheek([[base+11.,-26.],[base+37.,-41.],[355.,-45.],[424.,-44.],
			[446.,-39.],[445.,.0],[413.,2.],[338.,6.],[296.,.0]],2.21,metal,METAL,x-.48*s,1.)
		for slot in [[303.,-23.],[330.,-6.3],[403.,-7.01],[424.,-9.7]]:
			pin(Vector3(x,slot[0],slot[1]),s,3.41,DULL,.57)
		if s>0.:
			type_line(key,Vector3(x+1.1,376.,-30.),s,98.,11.41,"979990")
			mark(Vector3(x+1.14,377.,-19.),s,61.,6.6,21,"a49c8e")
		elif gas:
			for i in 3:pin(Vector3(x,319.+i*13.,-42.),s,2.1,BLUE,.43)
	bolt_window(349.,431.,-34.11,half+1.1,19.3)
	trigger_group(12.)
	banded_shaft(443.,l,-39.,barrel+1.91,barrel,OX,3.77 if sport else 9.41,"plain")
	turned(Vector3(0,0,toe),Y,[[431.,tube+1.41],[448.,tube+1.77,SLATE],[453.,tube,OX],
		[cap-35.,tube,BLUE],[cap-27.,tube+3.,LIP],[cap-21.,tube+3.,OX],[cap-19.,tube+1.34,LIP],
		[cap-17.,tube+2.41,OX],[cap-8.,tube+2.41,BLUE],[cap-4.,tube+.26,SLATE],
		[cap-3.,tube*.74,OX],[cap-3.,.0,DULL]],18)
	timber_band(cap-41.,(toe-39.)*.5,2.*tube+6.13,30.+tube*2.41,18.,BLUE)
	loop_eye(Vector3(0,cap-41.,toe+tube-.3),.8,-.1)
	if gas:
		notched_rail(281.,462.,-64.43)
		rail(490.,685.,-27.3,39.74,38.11,11.,paint[1],HIDE)
	fillet(461. if gas else 339.,l-17.,-60.5,7.8,15.84 if sport else 12.51)
	close_piece("Main")
	visible_bolt(378.,-34.11,"cross" if sport else "stem",LIP if gas else STEEL)
	begin()
	var start=452. if gas else 469.
	var w=45.2 if sport else 54.51
	var toe_h=toe+21.51 if sport else toe+24.71
	wrought([oval_row(start,w*.68,-28.,toe_h-4.),oval_row(start+6.,w*.91,-36.,toe_h),
		oval_row(start+24.,w,-37.,toe_h+1.),oval_row(end-27.,w,-34.,toe_h+1.1),
		oval_row(end-9.,w*.92,-32.,toe_h-1.71),oval_row(end,w*.62,-25.,toe_h-4.8)],paint[0],material_index,.73)
	if not gas:
		var n=11 if short else 10
		for j in n:
			var a=start+21.+j*(end-start-46.)/(n-1)
			var width=7.3 if short else 5.72
			wrought([oval_row(a,w+.66,-33.,toe_h+1.71),oval_row(a+1.1,w+3.,-33.,toe_h+2.41),
				oval_row(a+width,w+3.,-33.,toe_h+2.44),oval_row(a+width+.89,w+.22,-33.,toe_h+1.52)],
				paint[1] if short else "804632" if sport else "733b2c",material_index,.66)
		for side in [-1.,1.]:rail(388.,498.,toe-1.1,4.84,8.3,1.47,LIP,METAL,side*15.3)
	else:
		for side in [-1.,1.]:
			cheek([[475.,-17.],[644.,-22.],[662.,-14.],[643.,4.],[468.,6.]],3.77,paint[1],WEB,side*26.13,1.1)
			for j in 6:
				var y=498.+j*23.
				rail(y,y+14.,-27.,4.21,6.9,1.82,DULL,METAL,side*25.48)
	close_piece("Fore" if gas else "Pump")

func bow_spring(origin,side,span,hard,layer):
	var prev=[]
	var finish="755139" if not hard else "353832"
	var coat="ad8257" if not hard else "606354"
	var cell=GRAIN if not hard else HIDE
	var end=origin
	for j in 19:
		var t=j/18.
		var center=origin+Vector3(side*span*t,-175.*sin(t*1.47)+89.*pow(t,6.),-4.*t)
		var w=(1.-.53*t)*17.41
		var d=(1.-.43*t)*10.31
		var along=Vector3(side*span,-257.25*cos(t*1.47)+534.*pow(t,5.),-4.).normalized()
		var forward=Z.cross(along).normalized()*side
		var h=Z*w+forward*layer
		var v=forward*d
		var now=[center-h-v,center-h+v,center+h+v,center+h-v]
		if prev:
			for k in 4:
				var n=(k+1)%4
				var outward=[-Z,forward,Z,-forward][k]
				quad(prev[k],prev[n],now[n],now[k],outward,finish if k!=0 else coat,cell)
			var band=v*.27
			for zside in [-1.,1.]:
				var start=(prev[0 if zside<.0 else 2]+prev[1 if zside<.0 else 3])*.5
				var stop=center+zside*h
				var g=Z*zside*.28
				quad(start+band+g,start-band+g,stop-band+g,stop+band+g,zside*Z,finish if zside<.0 else coat,cell)
		prev=now
		end=center
		if j in [2,14,17]:
			shaft(center-along*5.41,center+along*5.41,w+1.,DULL,WEB,11)
	return end

func arbalest():
	var hard=cut=="light"
	var l=length_
	var tip=l-107.
	var span=290. if hard else 359.
	if hard:
		thumb_stock()
	else:grain_stock(false)
	slab_handle(paint[1],WEB)
	casing([[230.,-29.,43.,43.,6.1],[271.,-24.,46.,73.,8.31],[353.,-22.,47.1,74.,7.11],
		[404.,-25.1,40.41,65.,7.],[tip-22.,-34.,38.,45.,10.]],paint[0],material_index)
	rail(266.,tip+26.,-54.,27.,23.,5.6,OX)
	for s in [-1.,1.]:
		rail(309.,tip+38.,-62.,8.51,9.,2.3,SLATE,METAL,8.9*s)
		rail(259.,375.,-37.,3.62,19.11,1.34,paint[1],material_index,22.64*s)
		pin(Vector3(24.31*s,284.,-37.),s,4.31,LIP,.64)
		type_line(key,Vector3(24.71*s,335.,-37.),s,65.44,8.61,"beb7a5")
		pin(Vector3(23.41*s,348.,2.),s,3.9,BLUE,.74)
		for j in 5:rail(422.+j*18.,432.+j*18.,-18.,2.69,10.23,.84,DULL,HIDE,20.*s)
	# Flared lip and a deep undercut for the supporting hand.
	wrought([oval_row(413.,39.1,-21.,3.1),oval_row(427.,51.,-32.,12.),
		oval_row(485.,47.,-29.,9.86),oval_row(tip-12.,42.,-28.,2.81),
		oval_row(tip+7.,31.,-22.,-3.81)],paint[0],material_index,.71)
	rail(409.,tip-11.,-32.,72.11,8.67,3.,paint[1],material_index)
	trigger_group(13.)
	rail(252.,316.,-69.,27.21,24.,4.17,OX)
	cheek([[274.,-78.],[295.,-86.],[327.,-88.],[392.,-76.],[397.,-71.],[329.,-81.],[315.,-79.],[315.,-66.]],13.,SLATE)
	# Raised U sight frames the string without trapping it.
	for s in [-1.,1.]:rail(263.,284.,-82.,6.11,16.,1.74,GRIP,METAL,9.6*s)
	for side in [-1.,1.]:
		rail(tip-9.,tip+4.,-68.,5.41,36.,.84,OX,METAL,side*14.)
		shaft(Vector3(side*14.,tip-5.,-84.),Vector3(side*7.2,tip-5.,-84.),2.26,BRASS)
	rail(tip-21.,tip+23.,-38.,109.,41.,11.,BLUE)
	var nock=preload("res://bow_line.gd").NOCK*1000.
	for s in [-1.,1.]:
		var start=Vector3(s*32.,tip-5.,-39.)
		var at=bow_spring(start,s,span,hard,2.4*s)
		rail(tip-36.,tip+14.,-38.,39.,47.,7.,DULL,METAL,s*43.)
		coin(start-Z*24.+X*14.*s,-Z,6.,SLATE,OX)
		coin(start-Z*24.+X*14.*s-Y*19.,-Z,6.,SLATE,OX)
		turned(at,-Z,[[-10.,.0],[-10.,8.,BLUE],[-7.,12.,SLATE],[15.,10.21,OX],
			[17.,11.,LIP],[21.,11.,BLUE],[23.,6.31,OX],[31.,6.31,DULL],[32.,8.,SLATE],[33.,.0,OX]],15)
		var foot=Vector3(s*66.,l-7.,-38.)
		shaft(start+X*8.*s,foot,6.71,OX)
		shaft(foot,foot-X*67.*s,6.93,DULL,HIDE,12)
		shaft(foot-Y*9.,foot+Y*3.,7.91,BLUE)
	close_piece("Main")
	for s in [-1.,1.]:
		begin()
		var loop=preload("res://bow_line.gd").peg(key,s)*1000.
		shaft(loop,nock,1.81,"b4ad8f",WEB)
		shaft(loop,loop.lerp(nock,.086),2.43,DARK,WEB)
		shaft(nock,nock.lerp(loop,.151),2.38,"514639",WEB)
		close_piece("CordL" if s<.0 else "CordR")
	begin()
	var ferrule=Vector3(0,l-34.,-69.)
	shaft(nock,ferrule,4.45,"8b6747",GRAIN,12)
	turned(ferrule,Y,[[-13.,4.41],[-11.,5.12,SLATE],[.0,5.3,OX],[1.,6.1,LIP],[31.,.0,STEEL]],9)
	for i in 3:
		var rot=Basis(Y,i*TAU/3.-.5)
		var offset=rot.z
		var h=nock+Y*21.
		var a=h+offset*3.68
		var b=h+offset*13.41+Y*4.
		var c=h+offset*12.+Y*31.
		var d=h+offset*4.+Y*67.
		for s in [-1.,1.]:quad(a,b,c,d,s*rot.x,"8f533a" if i==2 else "aea38d",HIDE)
	close_piece("Quarrel")
