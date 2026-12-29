extends RefCounted
# Local Z points out of the storefront. The shutters have buckled,
# leaving glimpses through the openings into the gutted shop.
const P=preload("res://coast_props.gd")
var p
var stone
var ochre
var soot
var metal
var charred
var paint
var wood
var dark
var broken
var chrome

func box(pos,size,mat,solid="",yaw=0.):
	p.box(pos,size,mat,solid,yaw)

func shop(g,root,index):
	p=P.new()
	p.name="ScorchedShop"
	root.add_child(p)
	var z=g.zone
	p.setup(z)
	stone=z.surf("857d6b","concrete")
	ochre=z.surf("965136","brick")
	soot=z.surf("2f2926","brick")
	metal=z.surf("494340","steel")
	charred=z.surf("272426","wood")
	paint=z.surf(["465451","614136","494b5e"][index%3],"enamel")
	wood=z.surf("6b503d","wood")
	dark=z.surf("151617","concrete")
	broken=z.surf("827d70","steel")
	chrome=z.surf("a9a08f","steel")
	var name_=["ПЕКАРНЯ","УНИВЕРСАМ","ОБУВЬ"][index%3]
	var roof=4.251
	box(Vector3(0.,-.135,0.),Vector3(13.26,.704,7.6),stone,"stone")
	box(Vector3(0.,.055,4.237),Vector3(13.336,.173,1.16),stone,"stone")
	box(Vector3(0.,.222,.106),Vector3(12.814,.018,6.99),soot)
	box(Vector3(0.,2.03,-3.547),Vector3(13.,3.914,.428),soot,"stone")
	for side in [-1.,1.]:
		box(Vector3(side*6.314,2.069,.036),Vector3(.38,4.068,7.281),ochre,"stone")
		box(Vector3(side*6.521,3.793,.069),Vector3(.075,.295,7.875),stone)
		box(Vector3(side*6.519,.568,.005),Vector3(.047,.554,7.685),soot)
		for k in 4:
			var x=side*(2.288+1.105*k)
			box(Vector3(x,2.044,-3.791),Vector3(.19,3.832,.18),metal)
	for x in [-6.132,-2.192,1.21,6.114]:
		box(Vector3(x,1.766,3.615),Vector3(.526,3.395,.494),ochre if x!=1.21 else soot,"stone")
		box(Vector3(x,2.884,3.875),Vector3(.562,.264,.146),stone)
		box(Vector3(x,.349,3.851),Vector3(.581,.194,.106),metal)
	box(Vector3(.0,3.532,3.53),Vector3(13.045,1.21,.4),soot,"stone")
	box(Vector3(.0,3.662,3.784),Vector3(13.125,.781,.21),paint)
	for h in [3.265,4.065]:box(Vector3(.0,h,3.914),Vector3(13.237,.067,.136),broken)
	p.sign_text(name_,Vector3(-.443,3.681,3.91),.596,"d1c59d")
	for k in 7:
		var x=k*1.942-5.816
		if k in [4,5]:continue
		var reach=.724 if k==3 else 1.183
		box(Vector3(x,3.066,3.773+reach*.5),Vector3(1.94,.188,reach),metal if k==3 else stone)
		box(Vector3(x,3.04,3.781+reach),Vector3(1.921,.237,.1),paint)
		p.strut(Vector3(x-.656,2.62,3.604),Vector3(x-.656,3.006,3.738+reach),.071,metal)
	for pair in [[-4.16,3.518],[3.719,4.313]]:
		var x=pair[0]
		box(Vector3(x,.638,3.556),Vector3(pair[1],.878,.326),soot,"stone")
		box(Vector3(x,1.103,3.592),Vector3(pair[1],.089,.498),stone)
		for k in 5:
			var q=x+pair[1]*(k*.245-.49)
			var length=1.84 if k!=3 else .436
			box(Vector3(q,2.971-length*.5,3.647),Vector3(.062,length,.093),metal)
			var rows=4 if x<0. else (k+index)%3
			for j in rows:
				box(Vector3(q,2.838-j*.142,3.69),Vector3(pair[1]*.24,.127,.044),broken)
			var lip=Vector3(q,1.154,3.657)
			p.strut(lip,lip+Vector3(-.138,.215+.1*sin(q*3.632),.009),.043,chrome)
		box(Vector3(x,2.55,3.656),Vector3(pair[1],.057,.081),metal)
	# Twisted steel and charred shelving fill the two bays.
	box(Vector3(-.496,.675,3.543),Vector3(2.903,1.067,.458),charred,"wood")
	for i in 8:
		var x=-1.92+.384*i
		p.strut(Vector3(x,.484,3.479),Vector3(x+.198,1.883+.309*sin(2.6*i),3.767),.052,metal)
	p.strut(Vector3(-2.184,1.616,3.98),Vector3(1.108,.842,3.966),.123,charred)
	p.strut(Vector3(-2.085,.847,4.02),Vector3(1.148,2.466,4.006),.106,metal)
	for i in 7:
		var x=-1.877+i*.441
		p.strut(Vector3(x,2.863,3.464),Vector3(x+.11,2.345-.564*absf(sin(i*2.132+index)),3.554+.18*sin(i)),.09,broken)
	for j in 3:
		p.strut(Vector3(-2.103,2.737-.174*j,3.544),Vector3(1.168,2.54-.197*j,3.724),.124,metal if j!=1 else broken)
	p.block(Vector3(-.556,1.873,3.465),Vector3(2.948,1.889,.115),"metal")
	for j in 5:
		var x=-4.94+j*2.426
		box(Vector3(x,1.307,-2.754),Vector3(2.326,2.19,.424),charred)
		for tier in 4:box(Vector3(x,.696+tier*.492,-2.42),Vector3(2.32,.091,.409),metal)
		box(Vector3(x,.781,1.748),Vector3(1.942,1.055,.801),wood if j==0 else charred,"wood",sin(x)*.26)
	for i in 19:
		var x=-6.162+.687*i
		if i<8 or i>15:box(Vector3(x,roof,-.046),Vector3(.691,.132,7.664),metal)
		if i%2==1:
			var finish=Vector3(x+.39,2.468+sin(x),1.716) if i>=8 and i<=15 else Vector3(x,4.173,3.869)
			p.strut(Vector3(x,4.173,-3.857),finish,.179,charred)
			if i>8 and i<16:p.strut(Vector3(x,4.27,3.812),finish+Vector3(.665,-.68,-.663),.123,metal)
	box(Vector3(-4.47,4.923,-1.622),Vector3(1.158,1.35,.718),ochre)
	box(Vector3(-4.47,5.639,-1.622),Vector3(1.259,.126,.82),stone)
	for j in 63:
		var x=-6.22+12.534*fposmod(j*.618033,1.)
		var w=.044+.316*fposmod(j*.451,1.)
		var q=4.012+1.917*absf(sin(6.824*j+index))
		var y=.144 if q<4.85 else .014
		box(Vector3(x,y+w*.129,q),Vector3(w,w*.36,w*.558),[soot,metal,stone,dark][j%4],"",j*.927)
	p.finish()
