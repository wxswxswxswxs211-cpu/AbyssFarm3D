extends "res://stock_lines.gd"
# Sidearms use the same slide, frame, wheel and magazine names referenced
# by the hands, flash, inventory, mirror and the left-handed variant.
const CLIP_STYLES={
	"mag9":[.0,31.,22.,82.,15],"m_fnx":[3.,33.,23.,85.,15],"m_colt":[-2.,34.,16.,87.,7],
	"m_pm":[1.,30.,17.,68.,8],"m_p1":[.0,31.,17.,72.,8],"m_mk":[-.7,23.,15.,84.,10]
}
func pistol_clip(model,heel,open):
	var pose=CLIP_STYLES[model]
	var shift=pose[0]
	var half=pose[1]*.5
	var width=pose[2]
	var foot=heel+1.75
	var h=pose[3]
	var mid=27.+shift
	var ahead=mid+half
	var end=mid-half
	var tip=foot-h
	var dark="292e31"
	var liner="595e62" if model=="m_colt" else "353a3d"
	var pitch=.198 if model!="m_mk" else .245
	var y=mid+pitch*h
	cheek([[y-half+2.,tip],[y+half-.5,tip+.89],[ahead,foot],[end,foot],[y-half,tip+5.]],width,liner,METAL,.0,1.56)
	for s in [-1.,1.]:
		var x=s*width*.5
		var pair=Vector3(x,y-half+5.32,tip+5.42)
		bar(pair,Vector3(x,end+4.73,foot-4.),.94,SLATE)
		pair.y+=2.*half-10.5
		bar(pair,Vector3(x,ahead-4.83,foot-4.),.82,SLATE)
		var count=mini(7,pose[4]-1)
		for j in count:
			var u=(j+.65)/count
			var center=Vector3(x,y-h*u*pitch,tip+(h-11.)*u)
			shaft(center-X*s*.32,center+X*s*.14,1.82,"131519",METAL,8)
		cheek([[y-half,tip+5],[y-half+2,tip-1.],[y+1.63,tip-1.],[y+half,tip+3.]],1.6,OX,METAL,x,.32)
	cheek([[end-3.,foot-2.7],[ahead+6.2,foot+.64],[ahead+6.2,foot+3.96],[end-3.5,foot+2.]],width+5.,dark,METAL,.0,.83)
	cheek([[end-5.,foot],[ahead+8.96,foot+2.1],[ahead+9.,foot+6.8],[ahead+4.,foot+7.3],[end-4.6,foot+5.2]],
		maxf(27.,width+8.31),GRIP,HIDE,.0,1.33)
	if open:
		var c=y-half+3.67
		rail(c,y+half-2.71,tip+.03,width*.751,1.46,.38,VOID)
		rail(c+2.44,y+half-5.78,tip-.36,width*.52,1.93,.49,SLATE)
		shaft(Vector3(1.,c+1.47,tip-.84),Vector3(1.,y+half-7.42,tip-.84),1.87,"676864",METAL,9)

func sidearm():
	var wheel=family=="wheel"
	var standard=key=="pistol"
	var colt=key in ["ns_1911","ns_engraved"]
	var polymer=key in ["ns_g19","ns_fnx"]
	var short=key in ["ns_makarov","ns_pb","ns_p1","ns_snub","ns_derr","ns_rose"]
	var tiny=cut=="double"
	var span=length_
	var optic=-Book.sight_mm(key)
	var base=60.13 if standard else 42.18 if short else 57.27
	if tiny:base=36.71
	var top=base-1.24
	var steel="b3afa6" if tiny else "a4a7a7" if design[Book.FINISH]=="silver" else "434544" if colt else "404756" if short else "343b40"
	var shadow="636867" if tiny or design[Book.FINISH]=="silver" else "24272b"
	var alloy=paint[0] if polymer else steel
	var grip_tint="6a3c27" if standard else "78432c" if wheel else "683723" if colt and cut!="scroll" else "2a2929" if cut in ["quiet","flare","scroll"] else paint[0]
	var kind=GRAIN if wheel or standard or colt and cut!="scroll" else HIDE if cut in ["scroll","quiet","flare"] else material_index
	var frame_tile=HIDE if polymer else METAL
	var forward=65.32 if not tiny else 57.21
	var width=33.04 if polymer else 29.34 if colt or short else 31.84
	var tang=12. if tiny else 1.61 if polymer else .26 if colt or wheel else 3.11
	# Receiver / web under the moving upper.
	var bridge=113. if not tiny else 74.
	cheek([[tang+4.,-42.94],[bridge,-42.94],[bridge+7.8,-32.6],[bridge+5.4,-26.41],
		[bridge-4.,-23.5],[75.41,-22.14],[65.,-16.3],[59.,-7.92],[31.,-11.4],
		[21.,-13.64],[17.,-18.4],[11.,-21.7],[tang,-23.69],[tang-.64,-26.34],[tang+4.3,-30.51]],
		width,alloy,frame_tile,.0,2.24)
	# Distinct hand silhouettes. Grip contact stays centred on the palm.
	var bottom_rear=7.43 if colt else 1.72 if wheel or cut=="front" else 6.18 if short else 4.6
	var heel=47.33 if short else 49.37
	if tiny:heel=42.97
	var step=1.74 if polymer else .26
	var wrap=alloy if not wheel and not tiny and cut!="front" else grip_tint
	var material=frame_tile if not wheel and not tiny and cut!="front" else kind
	angle_grain=true
	var rows=[[-21.7,14.9,forward-3.,width-4.],[-15.64,15.6,forward+.5,width],
		[-9.2,17.36,forward+.21,width+.27],[-1.21,17.33,forward,width+1.61],
		[5.62,16.25,forward-1.,width+1.66],[11.52,14.71,forward-2.74-step,width+1.21],
		[top*.419,10.61,lerpf(forward,heel,.403),width+1.37],
		[top*.731,bottom_rear+.75,lerpf(forward,heel,.76),width+.27],
		[top-4.18,bottom_rear,heel-.44,width+.15],[top-.4,bottom_rear+.45,heel,width+.84],
		[top+1.01,bottom_rear+2.1,heel-.5,width-.16]]
	if wheel or cut=="front":
		rows=[[-26.8,9.,51.,22.54],[-18.66,12.41,57.,29.71],[-7.,18.5,62.82,32.7],[4.,17.,59.,33.84],
			[14.,11.91,52.41,36.8],[top*.58,5.08,49.,38.41],[top-7.,.75,51.7,38.1],[top-.61,1.34,51.9,35.6],[top+2.64,6.66,47.31,30.43]]
	palm(rows,wrap,material,.72 if wheel or cut=="front" else .473 if polymer else .49,20)
	for s in [-1.,1.]:
		var h=width*.5
		var x=s*(h+.95)
		if wheel or cut=="front":
			var c="552815" if wheel else "4a2e22"
			cheek([[23.,-8.],[39.,-12.54],[55.,-8.3],[54.28,2.96],[47.,top*.5],[44.,top-7.41],
				[38.,top-2.63],[11.,top-5.],[8.9,top-11.62],[14.97,top*.47]],5.32,c,CARE if wheel else GRAIN,16.99*s,1.08)
			coin(Vector3(s*19.67,32.,top*.43),s*X,3.23,BRASS,shadow,s*1.57)
			if cut=="front":
				for i in 9:
					var z=3.+i*5.
					inlay([Vector3(s*19.87,24.-i*1.41,z),Vector3(s*19.87,51.-i*1.16,z+.68)],.81,"341e18")
		elif tiny:
			cheek([[24.,-14.],[41.8,-15.],[52.,-9.2],[51.4,4.7],[44.7,top-4.],[40.14,top],[14.,top-1.14],[10.,top-4.21],[11.,19.5],[19.,1.02]],
				6.04,paint[0],HIDE,15.19*s,1.84)
			coin(Vector3(s*18.25,31.3,16.),s*X,3.02,BRASS,shadow,s*-.76)
		elif polymer:
			for j in 4:
				var a=Vector3(x+s*.28,24.7-j*3.12,9.+j*13.03)
				inlay([a,a+Y*25.24-Z*.23],1.15,paint[1],HIDE)
			cheek([[22.,-5.92],[51.,-7.],[56.,-3.21],[55.,3.],[50.,top*.58],[45.,top-4.7],
				[16.3,top-5.2],[13.32,top-9.16],[17.,top*.42]],
				1.39,paint[0],WEB,x,.35)
			rail(26,49,-2.61,1.2,8.,.49,paint[1],HIDE,s*(h+1.51))
			mark(Vector3(s*(h+2.34),37.5,-2.61),s,16.85,2.98,21,paint[1])
			if cut=="sight":
				for j in 4:pin(Vector3(s*(h+.47),39.61+7.2*j,-18.24),s,1.49,"4a3b2a",.28,false)
		else:
			var edge="412119" if kind==GRAIN else "1f2223"
			var sheet=CARE if kind==GRAIN else WEB
			var edge_x=h+1.85
			var face_x=h+2.52
			cheek([[22.4,-13.2],[49.1,-14.],[56.1,-9.31],[57.,-3.82],[48.,top*.627],[44.8,top-1.7],
				[12.,top-3.5],[10.,top-6.89],[19.,4.41]],5.91,grip_tint,kind,s*(h-.72),1.57)
			cheek([[25.,-7.75],[46.,-8.76],[52.,-5.81],[52.,2.81],[42.22,top-6.15],[16.,top-7.83],[16.84,top-13.],[23.1,2.]],
				1.36,grip_tint if not standard else "643a24",sheet,s*edge_x,.49)
			if colt or standard:
				for y in [-4.,top-13.43]:
					var p=Vector3(face_x*s,38.38-y*.231,y)
					if colt:
						var m=p+Z*5.62
						cheek([[m.y-7.,y],[m.y,y-6.4],[m.y+6.35,y],[m.y-.23,y+7.34]],.81,grip_tint,kind,m.x,.19)
					coin(p+X*s*.38,X*s,3.28,"494b4c",edge,1.39-y*.0087)
			else:
				coin(Vector3(face_x*s,34.,top*.62),s*X,3.86,STEEL,edge,1.3)
				var signet=Vector3(face_x*s,38.43,3.87)
				coin(signet,s*X,6.56,"323538",shadow)
				turned(signet,s*X,[[.36,5.93],[.58,5.6,STEEL],[.58,5.14,STEEL]],16)
				for k in 3:inlay([signet+Vector3(.61*s,-3.41,1.56-k*1.32),signet+Vector3(.61*s,3.41,1.56-k*1.32)],.44,"a39b80")
			if cut=="scroll":
				for j in 5:
					var pos=Vector3(s*(face_x+.92),39.98-1.84*j,6.61+5.97*j)
					turned(pos,X*s,[[-.41,4.39],[.05,3.55,BRASS],[.05,2.94,BRASS]],14)
					coin(pos+Y*(4.26 if j%2 else -4.26),s*X,1.26,BRASS,shadow)
		if not tiny:
			var press=Vector3(s*(h+.4),55.72,-14.63)
			coin(press,s*X,4.14,("363b40" if polymer else "494e50"),shadow)
			for j in 4:inlay([press+Vector3(s*.59,-2.92+j*1.61,-2.58),press+Vector3(s*.59,-2.26+j*1.61,2.82)],.54,shadow)
			coin(Vector3(s*h,83.3,-30.17),s*X,1.82,shadow,VOID)
			if not wheel:
				cheek([[23.,-32.34],[64.,-32.9],[73.,-31.45],[72.1,-27.23],[51.3,-27.4],[37.,-25.1],[24.,-26.8]],2.51,
					shadow,METAL,s*(h+.54),.56)
				for j in 3:rail(25.,41.-j,-31.+j*1.78,1.24,.72,.23,steel,METAL,s*(h+1.76))
				coin(Vector3(s*(h+1.83),66.,-30.11),s*X,2.54,steel,shadow)
	angle_grain=false
	# Rounded, swept and squared bows have distinct silhouettes.
	if not tiny:
		if polymer:
			loop_bar([[56.,3.9],[61.,7.2],[69.,9.81],[93.,9.1],[106.,8.11],[109.,5.81],[110.,-.8],[111.,-5.1],
				[115.,-10.91],[113.,-24.6]],11.37,5.68,alloy,HIDE)
		elif wheel:
			loop_bar([[55.,3.],[62.,6.2],[73.,10.41],[87.,11.63],[100.,10.1],[108.,7.3],[113.,2.36],
				[115.,-4.52],[113.,-13.2],[108.2,-18.5],[99.,-24.66]],11.8,4.09,steel)
		else:
			loop_bar([[55.,2.21],[63.,6.2],[73.,8.6],[89.,8.8],[97.,7.54],[103.,4.91],[107.,-.22],
				[108.,-7.42],[106.,-15.12],[103.2,-20.81],[98.3,-25.14]],11.72,4.11,steel)
		if colt:
			cheek([[59.,-21.1],[80.42,-21.1],[78.,-15.7],[77.1,-9.88],[78.,-4.76],[80.97,1.63],[59.,1.87]],9.63,"737676",METAL,.0,.86)
			for j in 3:pin(Vector3(4.87,69.,-15.+j*5.26),1.,1.72,shadow,.4,false)
		else:
			loop_bar([[82.,-26.],[79.,-20.],[77.29,-14.42],[77.54,-8.11],[79.21,-3.46],[83.31,1.17],[86.,2.1]],
				8.57,4.82,"777069" if wheel else GRIP)
			if polymer:loop_bar([[84.,-23.],[80.,-15.22],[81.,-8.48],[84.,-3.01]],2.9,1.66,VOID)
	if not polymer and not tiny:
		cheek([[4.86,-56.],[18.,-54.],[22.63,-40.],[16.,-32.],[9.,-31.3],[5.42,-42.2],[.3,-47.],[-.7,-53.]],
			9.6,shadow,METAL,.0,.81)
		for j in 4:block(Vector3(0.,1.36+j*2.12,-54.43-.43*j),Vector3(9.34,.85,1.56),steel,METAL)
	if wheel:wheel_gun(span,steel,shadow,optic)
	elif tiny:duet(span,steel,shadow,optic)
	elif cut in ["front","flare","tube","quiet","scope"]:tube_gun(span,steel,shadow,optic)
	else:sliding(span,steel,shadow,optic,polymer,colt,alloy,width,standard)
	var magazine_id="mag9" if standard else Book.mag(key)
	if magazine_id:
		begin()
		pistol_clip(magazine_id,base,false)
		close_piece("Mag1")


func iron_notch(rear,front,top,narrow=false):
	rear_iron(rear,top,narrow)
	front_iron(front,top,narrow)

func rear_iron(rear,top,narrow):
	var tint="27292b"
	var pad=1.7 if narrow else .0
	rail(rear-7.57,rear+11.,top+9.71,26.17-pad,8.7,1.78,tint)
	for s in [-1.,1.]:
		cheek([[rear-8.41,top+6.9],[rear-7.64,top+.37],[rear-6.31,top],[rear+1.8,top],
			[rear+9.08,top+8.91],[rear-7.66,top+8.94]],8.82-pad,tint,METAL,s*(7.54-pad*.58),.74)
		shaft(Vector3((7.42-pad*.61)*s,rear-8.66,top+3.82),Vector3((7.42-pad*.61)*s,rear-7.31,top+3.82),1.41,"e1d5b3",PAINT,11)

func front_iron(front,top,narrow):
	var pad=1.7 if narrow else .0
	var tint="27292b"
	cheek([[front-8.37,top+14.],[front-5.11,top+.17],[front+1.14,top],[front+7.74,top+14.]],
		4.86-pad,tint,METAL,.0,.56)
	block(Vector3(.0,front-5.83,top+3.3),Vector3(1.68,1.91,2.95),"ded1b0")

func slide_section(y,w,high,low,r,flipped=false):
	# Crown curves differ even when both variants use the same hand.
	var a=clampf(r,1.83,w-.26)
	var step=2.7 if not flipped else 4.53
	return [y,[[0.,high],[w-a,high+.05],[w-a*.58,high+.15*a],[w-a*.225,high+.381*a],[w-.27,high+a*.76],
		[w,high+a],[w,low-step],[w-.78,low-1.04],[w-2.47,low],[0.,low]]]

func sliding(span,steel,shadow,top,polymer,colt,alloy,width,standard):
	var short=key=="ns_makarov"
	var p1=key=="ns_p1"
	var cz=key=="ns_cz"
	var fn=key=="ns_fnx"
	var tint="35393a" if polymer else steel
	var reach=span-14. if polymer else span*.692 if colt or p1 else span*.823
	var color=HIDE if polymer else METAL
	var base_w=width-.24
	if polymer or cz or standard:
		var extent=reach-(17. if fn else .0)
		wrought([[104.,[[0.,-43.],[base_w*.49,-43.],[base_w*.49,-30.],[base_w*.43,-25.],[0.,-25.]]],
			[115.,[[0.,-43.],[base_w*.49,-43.],[base_w*.482,-31.],[base_w*.44,-26.],[0.,-26.]]],
			[extent,[[0.,-43.],[base_w*.48,-43.],[base_w*.48,-33.],[base_w*.37,-28.],[0.,-28.]]]],alloy,color)
		rail(109.,extent,-37.,base_w+.38,4.41,1.46,alloy,color)
		for i in (4 if fn or standard else 2):
			var y=116.28+i*11.83
			rail(y,y+8.85,-27.57,28.37,5.56,1.3,alloy,color)
	else:
		rail(79.,reach,-37.68,28.29,13.,3.84,alloy,METAL)
		rail(97.,reach-1.,-31.87,17.44,4.96,1.89,alloy)
	rail(13.,reach,-40.12,32.,1.95,.65,shadow)
	if colt or cz:
		cheek([[.06,-45.],[5.,-44.],[20.,-26.],[29.,-24.],[23.,-18.],[15.,-21.],[4.,-23.],[.0,-28.]],
			18.,steel,METAL,.0,1.25)
		for s in [-1.,1.]:
			coin(Vector3(s*(width*.5+1.),18.,-37.27),s*X,4.21,shadow,VOID)
			rail(14.25,31.92,-35.34,3.,4.23,.75,steel,METAL,s*(width*.5+2.18))
	# The front ring has real thickness. Chamber lugs are visible when
	# looking down over the locked-open sleeve.
	var r=8.41 if p1 or short else 9.84
	var z=-55.
	var bright=STEEL if not colt else "81878a"
	shaft(Vector3(0,55.,z),Vector3(0,span-7.,z),r,bright,METAL,18)
	crown(Vector3(.0,span,z),r,5.48,bright,"6e7171",8.12)
	shaft(Vector3(0,84.,-41.14),Vector3(0,span-4.6,-41.14),4.41,shadow,METAL,12)
	coin(Vector3(0,span-4.61,-41.14),Y,3.83,steel,shadow)
	casing([[62.,-57.91,18.,16.,1.], [68.,-60.77,23.,21.,2.17],[94.,-60.4,22.,19.,1.94],[103.,-56.84,18.,17.,3.]],
		"696c6b" if not standard else SLATE)
	close_piece("Frame" if standard else "Main")
	begin()
	var w=15.72 if colt else 15.06 if cz else 17.31 if fn else 16.27
	var nose=span-2.37
	var curve=12.34 if colt or p1 else 10.28 if short else 8.52 if cz or standard else 3.07
	var high=-71.94 if cz else -69.84 if short else -72.35
	var low=-43.52 if cz else -38.2 if polymer else -39.19
	var post=119.34 if p1 else nose-14.4
	var cap=slide_section(nose,w-1.44,high+1.74,low-.82,curve,cz)
	if p1:
		# Open-topped profile, narrow flanks and a distinct front hoop.
		wrought([slide_section(6.,w-1.57,high+1.,low-.62,curve),slide_section(9.,w,high,low,curve),
			slide_section(76.,w,high,low,curve),slide_section(84.6,w-.73,high+5.,low-.39,curve)],tint)
		for s in [-1.,1.]:
			cheek([[77.,-52.],[98.,-50.],[129.,-49.37],[nose-11.,-52.61],[nose-11.,-40.52],[92.,-39.41],[77.,-39.22]],
			5.84,tint,METAL,12.13*s,.79)
		wrought([slide_section(nose-14.,w-1.,high+2.44,low,curve),cap],tint,METAL,.371,false)
	else:
		var behind=3.61 if not colt else 8.1
		wrought([slide_section(behind,w-2.3,high+2.,low-2.6,curve,cz),
			slide_section(behind+2.9,w-.33,high+.43,low-.08,curve,cz),
			slide_section(behind+6.1,w,high,low,curve,cz),slide_section(post,w,high,low,curve,cz),
			slide_section(nose-1.91,w-.35,high+.29,low-.22,curve,cz),cap],tint,METAL,.34,false)
	hollow_face(cap[1],nose,z,10.24,tint)
	turned(Vector3(0,nose,z),Y,[[-.1,10.85],[.52,10.23,tint],[.51,r+.11,shadow],[-3.,r+.17,VOID]],18)
	if p1:
		iron_notch(18.,nose-6.1,top,true)
	else:
		rail(12.,nose-11.,high-.05,9.54 if colt else 15.9,1.59,.41,shadow)
		rail(61.,106.,high-.37,18.76,1.56,.51,shadow)
		rail(65.6,102.,high-.88,16.33,1.58,.57,"666968")
		for j in 2:
			rail(105.+5.83*j,106.9+j*5.83,high-.74,14.23,1.66,.33,tint)
		iron_notch(19.,nose-17.,top,short or colt)
		# The opening and extractor are only present on one flank.
		cheek([[59.,high+6.72],[102.,high+6.91],[103.,-58.61],[97.25,-53.17],[68.82,-52.35],[59.,-56.69]],1.41,
			"171b1d",METAL,w-.44,.24)
		cheek([[64.4,high+9.1],[100.41,high+9.14],[100.9,-58.61],[94.56,-55.1],[70.39,-54.81],[64.42,-57.]],
			1.4,"636764",METAL,w-.05,.25)
		rail(42.,65.5,-57.95,1.52,5.04,.67,shadow,METAL,w+.16)
		coin(Vector3(w+.96,53.31,-57.63),X,1.61,SLATE,VOID)
	for s in [-1.,1.]:
		var count=7 if polymer else 12 if colt else 9
		var pitch=4.35 if polymer else 2.27 if colt else 3.26
		gripper(14.41,-51.71,count,s,w-.08,pitch,.152 if polymer else .24,tint,STEEL,shadow,17.76 if not cz else 13.7)
		if cz or fn or standard:
			gripper(nose-38.,-54.,6,s,w-.06,3.84,.19,tint,STEEL,shadow,14.8)
		if p1:
			type_line(key,Vector3(s*(w+.31),57.3,-51.5),s,26.,4.03,tint)
		elif s<0:
			type_line(key,Vector3(s*(w+.16),span*.53,-53.87),s,56.24 if not short else 44.24,5.47,tint)
			mark(Vector3(s*(w+.11),span*.54,-47.76),s,27.73,2.43,11,tint)
		else:
			mark(Vector3(s*(w+.16),span*.67,-52.13),s,31.8,2.57,21,tint)
		if colt:
			rail(16.,51.74,-39.17,1.51,3.07,.47,shadow,METAL,(w-.82)*s)
		if cut=="scroll":
			for k in 9:
				var at=Vector3(s*(w+.38),span-79.47+7.36*k,-50.67)
				for j in 12:
					var u=j*.518
					var v=u+.523
					var a=at+Vector3(.0,cos(u),sin(u))*(.23*j+1.04)
					var b=at+Vector3(.0,cos(v),sin(v))*(.23*j+1.27)
					inlay([a,b],.63,"aa8550")
	if fn:
		for s in [-1.,1.]:
			cheek([[21,-73],[23,-91],[29,-96],[38,-93],[38,-74]],3.61,shadow,METAL,12.39*s,.93)
		rail(24,38,-96,27,4,1.54,shadow)
		rail(14.,43.,-73.78,31.21,5.27,1.32,shadow)
		# Fine auxiliary post inside the reflex frame.
		shaft(Vector3(0.,26.,-74.21),Vector3(0.,26.,top),.63,shadow,METAL,6,.425)
		block(Vector3(0.,26.,top),Vector3(1.63,.82,1.52),"c76240",PAINT)
	close_piece("Slide")

func wheel_gun(span,steel,shadow,top):
	var snub=key=="ns_snub"
	cheek([[6.,-47.],[11.,-66.],[18.21,-75.34],[24.,-79.41],[38.,-80.4],[111.1,-80.2],[123.,-77.86],
		[134.,-71.63],[134.45,-53.],[125.11,-52.72],[116.,-68.8],[107.,-73.3],[48.,-73.3],[43.8,-65.56],
		[41.1,-43.],[61.1,-38.89],[62.,-26.64],[25.,-22.]],27.42,steel,METAL,.0,2.43)
	cheek([[35.,-42.],[44.,-44.],[54.,-23.],[97.,-23.],[107.,-31.],[109.,-63.],[122.,-67.18],
		[139.,-60.],[136.,-34.],[129.,-25.],[118.,-19.1],[86.,-15.1],[63.,-14.4],[47.,-18.]],
		29.89,steel,METAL,.0,1.84)
	# Full and compact variants share the moving pivot but not the rib
	# underneath the front or the stepped sight.
	shaft(Vector3(0,122.,-55.),Vector3(0,span-8.,-55.),13.,steel,METAL,20)
	crown(Vector3(0,span,-55.),13.,5.94,steel,steel,9.41)
	cheek([[114.,-52.5],[span-1.82,-50.11],[span-1.84,-32.8],[span-6.43,-27.6],[span-15.,-27.42],
		[142.,-27.65],[122.34,-24.],[114.42,-33.]],19.83,steel,METAL,.0,2.73)
	casing([[117,-69.,15.5,14.,2.],[133,-67.18,15.,12.,2.31],[span-4.12,-67.1,13.28,12.54,2.13]],steel)
	iron_notch(22.73,span-20.61,top,true)
	rail(11.,49.,top+7.12,18.,6.9,1.33,shadow)
	rail(span-29.12,span-8.36,top+12.45,11.14,5.1,.82,steel)
	cheek([[span-25.11,top+4.23],[span-22.14,top+1.07],[span-16.,top+1.62],[span-19.,top+5.47]],4.31,"9e4030",PAINT,.0,.22)
	if not snub:
		for j in 5:rail(155.+j*29.36,175.+j*29.36,-73.56,11.95,1.73,.44,shadow)
	for s in [-1.,1.]:
		var v=X*s
		coin(Vector3(13.84*s,26.,-52.43),v,4.54,shadow,VOID)
		gripper(19.8,-50.3,6,s,14.73,2.33,.0,steel,STEEL,shadow,6.62)
		coin(Vector3(15.01*s,45.4,-26.38),v,2.01,shadow,OX,.64)
		rail(117.61,span-6.43,-41.55,1.24,8.3,.31,shadow,METAL,s*9.43)
		shaft(Vector3(9.7*s,119.36,-39.63),Vector3(9.7*s,minf(span-11.,198.),-39.63),2.3,steel,METAL,10)
		type_line(key,Vector3(13.39*s,lerpf(131.,span-6.,.5),-55.),s,29.12 if snub else 64.3,4.52,steel)
	# Raised recoil shield. Its front edge sits behind the cartridge relief.
	turned(Vector3(0,0,-49.),Y,[[34.,12.12],[37.83,17.4,steel],[41.62,22.72,steel],[46.48,23.33,steel],
		[47.38,22.14,shadow],[47.38,7.07,shadow],[50.,7.07,shadow],[50.,.0,shadow]],30)
	close_piece("Main")
	begin()
	var base=Vector3(.0,.0,-49.)
	turned(base,Y,[[49.,.0],[49.,22.7,shadow],[50.71,25.7,steel],[54.,25.7,steel],[54.4,25.07,shadow],[55.,25.7,steel],
		[61.82,25.68,steel],[62.05,25.37,shadow],[62.79,25.64,steel]],36)
	# Six scallops taper out of the front of the rotating chamber.
	var last=[]
	for row in [[62.61,0.],[67.,.46],[72.3,1.],[101.62,1.],[104.51,.94],[105.34,.0]]:
		var ring=[]
		var normals=[]
		for i in 72:
			var angle=TAU*i/72.
			var u=X.rotated(Y,angle)
			var relief=pow(maxf(.0,cos(6.*angle)),2.2)*row[1]
			var slope=sin(6.*angle)*maxf(.0,cos(6.*angle))*row[1]*1.27
			ring.append(base+Y*row[0]+u*(25.69-3.24*relief))
			normals.append(u.rotated(Y,-slope))
		if last:
			for i in 72:
				smooth_panel(last[i-1],last[i],ring[i],ring[i-1],normals[i-1],normals[i],normals[i],normals[i-1],steel,METAL)
		last=ring
	turned(base,Y,[[105.27,25.7],[106.1,24.8,steel,.17],[106.1,.0,shadow]],36)
	shaft(base+Y*49.,base+Y*106.,20.83,shadow,METAL,30)
	for j in 6:
		var axis=X.rotated(Y,(j+.5)*PI/3.)
		var at=base+axis*15.17
		coin(at+Y*48.97,-Y,5.29,BRASS,shadow)
		coin(at+Y*48.56,-Y,2.52,STEEL,shadow)
		coin(at+Y*106.13,Y,5.38,"121414",shadow)
		var rot=Basis(Y,(j+.29)*PI/3.)
		block(base+rot.x*25.72+Y*58.13,Vector3(.51,3.83,3.71),shadow,METAL,rot)
	close_piece("Cylinder")

func duet(span,steel,shadow,top):
	var tint="8f7853" if key=="ns_rose" else steel
	cheek([[8.,-29.],[3.,-47.],[10.,-64.],[18.,-71.],[37.,-68.],[52.,-59.41],[46.,-31.],
		[44.,-24.],[25.,-17.]],27.83,steel,METAL,.0,2.37)
	cheek([[26.1,-67.],[95.,-67.],[97.,-59.23],[86.,-53.],[86.,-30.],[66.,-23.],[32.,-22.]],
		16.31,shadow,METAL,.0,1.81)
	for z in [-55.,-32.62]:
		shaft(Vector3(0,38.36,z),Vector3(0,span-6.31,z),11.82,tint,METAL,18)
		crown(Vector3(0,span,z),11.82,5.11,tint,steel,6.67)
	rail(40.,span-2.61,-43.82,12.72,7.71,1.91,tint)
	rail(21.,span-7.21,-67.87,11.32,6.13,1.46,steel)
	shaft(Vector3(.0,65.,-32.),Vector3(.0,106.,-32.),13.73,steel,METAL,18)
	loop_bar([[77.,-25.],[76.,-18.],[77.,-10.52],[83.42,-7.54]],6.82,4.26,tint)
	for s in [-1.,1.]:
		rail(19.,92.,-63.71,2.6,5.27,.94,shadow,METAL,s*9.67)
		coin(Vector3(14.13*s,28.6,-37.3),s*X,3.21,tint,shadow,s*1.29)
		coin(Vector3(13.82*s,85.41,-32.13),s*X,4.04,shadow,GRIP,.75)
		type_line(key,Vector3(s*12.13,77.7,-54.2),s,35.33,3.41,tint)
	iron_notch(20.,span-14.67,top,true)
	close_piece("Main")

func silent_receiver(pb,steel,shade,top):
	# Keep the sound moderator, barrel and front sight on the frame.
	# The short cover and the scalloped bolt have different rear grips.
	var length=71.4 if pb else 9.93
	var centre=Vector3(0.,0.,-55.)
	var start=69. if pb else 11.8
	shaft(centre+Y*5.7,centre+Y*108.3,12.1,VOID,METAL,16)
	turned(centre,Y,[[start,16.07,shade],[start+1.1,17.14,steel],
		[100.7,17.14,steel],[101.34,17.74,shade],[104.8,17.74,steel],[106.3,16.81,shade]],20)
	for s in [-1.,1.]:
		rail(start+1.72,99.7,-52.42,1.61,15.34,2.44,steel,METAL,s*16.27)
		if not pb:type_line(key,Vector3(17.21*s,62.,-51.52),s,46.12,4.61,steel)
	if not pb:
		rear_iron(24.17,top,true)
		cheek([[53.,-67.],[82.,-67.],[85.,-61.],[83.,-52.],[53.,-52.]],1.24,shade,METAL,-15.94,.63)
		cheek([[55.,-66.],[81.,-66.],[83.,-61.],[81.,-53.],[55.,-53.]],.58,SLATE,METAL,-16.74,.51)
	close_piece("Main")
	begin()
	if pb:
		wrought([slide_section(3.,14.28,-70.,-39.,4.12),slide_section(6.,16.94,-72.5,-37.8,3.6),
			slide_section(length-1.42,16.94,-72.5,-37.8,3.6),slide_section(length,15.99,-71.31,-38.9,3.45)],steel,METAL,.28,false)
		for s in [-1.,1.]:
			type_line(key,Vector3(17.1*s,49.,-54.2),s,31.3,3.75,steel)
			for j in 7:
				rail(10.+j*2.73,11.49+j*2.73,-53.87,.64,22.27,.41,shade,METAL,s*17.07)
			coin(Vector3(s*17.37,32.41,-49.11),s*X,1.73,shade,VOID)
		rear_iron(24.17,top,true)
	else:
		turned(centre,Y,[[.15,11.92,shade],[1.5,15.4,SLATE],[length,15.4,steel],[length+.8,13.91,shade]],18)
		for s in [-1.,1.]:
			rail(1.24,10.76,-55.,10.34,24.1,2.46,steel,METAL,s*15.4)
			for j in 4:
				rail(2.2+j*2.,3.04+j*2.,-55.,.74,18.72,.39,shade,METAL,s*20.64)
	shaft(centre+Y*(length-2.),centre+Y*(length+31.95),11.42,SLATE,METAL,18)
	close_piece("Slide")

func tube_gun(span,steel,shadow,top):
	var is_signal=cut=="flare"
	var broom=cut=="front"
	var hush=cut=="quiet"
	var horn=cut=="scope"
	var tint=paint[0] if is_signal else steel
	var h=18.67 if is_signal or hush else 10.89 if horn else 9.83 if broom else 14.03
	var shade=paint[1] if is_signal else shadow
	var finish=19.32 if is_signal else 16.31
	if broom or horn or is_signal:
		rail(11.,113.,-54.,finish*2.,36.,6.41,tint)
		rail(4.,103.4,-72.16,19.43,3.54,1.06,shade)
		for s in [-1.,1.]:
			coin(Vector3(finish*s,26.3,-51.),X*s,4.21,shade,VOID,-.46)
			type_line(key,Vector3((finish+.14)*s,72.31,-54.4),s,56.14,4.39,tint)
	if broom:
		rail(span-29.34,span-10.23,-66.37,8.8,7.64,1.38,shade)
		cheek([[82.,-61.],[151.,-63.3],[153.,-38.],[147.,1.42],[111.18,1.42],[104.,-32.6],[82.,-35.]],
			32.81,steel,METAL,.0,1.61)
		for s in [-1.,1.]:
			cheek([[111.,-50.],[147.,-51.1],[143.13,-5.78],[115.47,-5.38]],2.11,shadow,METAL,16.14*s,.51)
			rail(116.,141.,-27.,1.86,38.,1.,steel,METAL,s*16.67)
			coin(Vector3(17.64*s,126.67,-14.14),s*X,1.88,shadow,OX,-.41)
		rail(112.,147.71,1.69,34.,4.72,.81,shadow)
		rail(38.,107.1,-74.32,13.71,4.1,.67,steel)
		for j in 7:rail(43.7+j*8.11,45.1+j*8.11,-76.74,11.61,.94,.23,SLATE)
	# Ring changes break up the long, unrelieved cylinders in side view.
	var origin=Vector3(0.,0.,-55.)
	var start=149.3 if broom else 103.71
	turned(origin,Y,[[start-4.1,h*1.11],[start+4.91,h*1.11,shade],[start+9.91,h,steel if not is_signal else tint],
		[span-12.31,h*.96,tint],[span-10.11,h*.99,tint,.12],[span-5.96,h*.98,tint]],20)
	if broom or horn:
		rail(113.,start+1.81,-56.,23.1,24.,6.,tint)
	if is_signal:
		cheek([[1.,-24.],[12.,-28.11],[30.,-21.61],[42.,-14.76],[26.,-11.1],[11.,-15.37]],17.,shadow,HIDE)
		for y in [105.,span-13.]:shaft(origin+Y*y,origin+Y*(y+6.),h+1.54,shade,METAL,18)
		for s in [-1.,1.]:
			coin(Vector3(s*19.38,96.,-44.16),s*X,3.82,"342e2c",shade)
			coin(Vector3(s*19.36,39.93,-45.14),s*X,2.81,shade,OX,.42)
	elif hush:
		for j in 7:shaft(origin+Y*(121.+j*5.31),origin+Y*(123.83+j*5.31),h+.82,shadow,METAL,20)
		shaft(origin+Y*(span-21.),origin+Y*(span-17.),h+.29,shadow,METAL,20)
	elif not broom:
		shaft(origin+Y*108.,origin+Y*112.,h+1.67,shade,METAL,16)
	crown(origin+Y*span,h*.99,h*.83 if is_signal else 4.11 if not broom else 5.13,tint,shade,7.9)
	if hush or cut=="tube":
		front_iron(span-19.23,top,true)
		silent_receiver(hush,steel,shade,top)
		return
	if horn:glass(89.,-55.,.638)
	else:iron_notch(24.17,span-19.23,top,true)
	close_piece("Main")
