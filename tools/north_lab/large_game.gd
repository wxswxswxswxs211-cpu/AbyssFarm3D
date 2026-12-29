extends "res://field_guide.gd"
# Land animals in metres. Sections run along the spine, then a separate
# chain for each limb. A point on the nose moves with the neck and skull.
const SPECIES={
	"stag":{"hide":"8d5f40","mane":"5f4230","flank":"ad8059","belly":"d6b089","sock":"593d30","hoof":"3b302b","snout":"3c302a","height":1.19,
		"shoulder":Vector3(.145,.883,-.422),"hip":Vector3(.141,.917,.454),"neck":Vector3(0.,.95,-.436),"head":Vector3(0.,1.423,-.74),"nose":Vector3(0.,1.235,-1.086),"rear":Vector3(0.,1.07,.698)},
	"bear":{"hide":"584130","mane":"493629","flank":"684c39","belly":"453527","sock":"3c3029","hoof":"2d2523","snout":"ac8464","height":1.31,
		"shoulder":Vector3(.221,.839,-.498),"hip":Vector3(.237,.839,.459),"neck":Vector3(0.,.972,-.45),"head":Vector3(0.,1.055,-.966),"nose":Vector3(0.,.92,-1.338),"rear":Vector3(0.,.879,.889)},
	"boar":{"hide":"51463c","mane":"342f29","flank":"665440","belly":"624a32","sock":"3d352f","hoof":"332b28","snout":"725548","height":.878,
		"shoulder":Vector3(.132,.504,-.336),"hip":Vector3(.123,.521,.314),"neck":Vector3(0.,.581,-.341),"head":Vector3(0.,.54,-.611),"nose":Vector3(0.,.326,-.973),"rear":Vector3(0.,.656,.535)},
	"cow":{"hide":"864533","mane":"6b382a","flank":"9e5940","belly":"d4c2a5","sock":"683e31","hoof":"4c3c33","snout":"b58475","height":1.375,
		"shoulder":Vector3(.179,.916,-.551),"hip":Vector3(.186,.949,.62),"neck":Vector3(0.,1.029,-.547),"head":Vector3(0.,1.196,-1.018),"nose":Vector3(0.,.858,-1.369),"rear":Vector3(0.,1.25,.863)}
}
const JACKETS={
	"stag":[[-.71,.879,.015,.061,1],[-.592,.91,.154,.248,0],[-.402,.926,.221,.294,0],[-.227,.907,.214,.288,2],[.116,.887,.237,.247,2],[.392,.929,.205,.237,0],[.565,.935,.183,.252,0],[.691,.901,.157,.198,3],[.776,.913,.071,.1,3],[.782,.913,0.,0.,3]],
	"bear":[[-.863,.871,.068,.13,1],[-.733,.883,.292,.353,1],[-.516,.852,.385,.493,2],[-.308,.855,.407,.432,0],[.0,.792,.413,.406,0],[.363,.797,.386,.413,1],[.566,.795,.371,.442,0],[.787,.777,.305,.364,0],[.917,.748,.157,.226,1],[.951,.74,.02,.062,1]],
	"boar":[[-.653,.535,.041,.12,1],[-.489,.562,.169,.272,1],[-.341,.557,.225,.354,0],[-.159,.562,.224,.318,0],[.087,.516,.218,.316,2],[.233,.526,.217,.273,0],[.387,.532,.183,.252,0],[.543,.505,.132,.169,1],[.608,.477,.011,.041,1]],
	"cow":[[-.823,.932,.027,.09,1],[-.67,.941,.222,.356,0],[-.524,.945,.282,.431,0],[-.417,.946,.319,.418,0],[-.282,.946,.349,.391,3],[.03,.916,.41,.411,3],[.23,.904,.379,.419,0],[.448,.944,.328,.38,0],[.637,.941,.32,.415,0],[.761,.951,.292,.387,3],[.868,.906,.273,.337,0],[.94,.892,.143,.157,0],[.971,.892,0.,0.,1]]
}
const SOOT="292329"
var type=""
var d
var antlers=false
var body
var neck
var face

func build(species):
	type="stag" if species=="hind" else species
	antlers=species=="stag"
	d=SPECIES[type]
	var shades=[d.hide,d.mane,d.flank,d.belly]
	body=joint("Rig",spine_root())
	var path=[]
	for r in JACKETS[type]:
		path.append([r[0],r[1],r[2],r[3],shades[r[4]],d.belly])
	loft(path,12)
	if type=="cow":
		oval(Vector3(0.,.552,.512),Vector3(.197,.156,.222),"c29b81","a48071")
		for s in [-1,1]:
			for j in [-1,1]:
				var p=Vector3(.087*s,.466,.488+.062*j)
				stem(p,p+Vector3(.012*s,-.127,.007*j),.029,.012,"bf8c81")
	elif type=="boar":
		for i in 16:
			var a=Vector3(sin(i*7.2)*.024,.836-.022*absf(i-5.),-.48+.052*i)
			var b=a+Vector3(.0,.113+.023*sin(i*1.7),.131)
			feather(a-X*.044,b,Z*.082,-X,"473b2c",d.mane)
			feather(a+X*.044,b,Z*.082,X,d.mane,"3b3531")
	elif type=="bear":
		for s in [-1,1]:
			for j in 9:
				var p=Vector3(s*(.225+sin(j*.4)*.081),1.071,-.785+j*.05)
				feather(p,p+Vector3(s*.074,-.316-.109*sin(j*5.),.067),Z*.058,X*s,d.flank,d.mane)
	for s in [-1.,1.]:
		limb(s,true)
		limb(s,false)
	tail()
	skull()

func spine_root():
	return Vector3.UP*d.shoulder.y

func limb(s,front):
	var bear=type=="bear"
	var boar=type=="boar"
	var stag=type=="stag"
	var a:Vector3=d.shoulder if front else d.hip
	a.x*=s
	var v=a.y
	var k=Vector3(a.x*1.094,v*(.525 if front else .508),a.z+v*(.022 if front else .134))
	var ankle=Vector3(k.x*.997,v*(.148 if not bear else .159),a.z+v*(.031 if front else .052))
	var width=(.119 if front else .129) if stag else (.198 if front else .229) if bear else .111 if boar else (.162 if front else .178)
	var upper=joint(("F" if front else "H")+("L" if s<0 else "R"),a,body)
	var center=a+Y*(v*.021)
	oval(center,Vector3(width*.824,v*.32,width*1.36),d.hide,d.flank if stag else d.hide,9,5)
	var knee=a.lerp(k,.542)+(Z if front else -Z)*width*.518
	stem(a,knee,width*.92,width*.768,d.hide,9)
	stem(knee,k,width*.765,width*(.457 if not bear else .71),d.flank if not bear else d.hide,9)
	if not front and not bear:
		oval(knee,Vector3(width*.705,width*.959,width*1.023),d.hide,d.flank,8,4)
	var lower=joint("Knee",k,upper)
	var r=width*(.32 if stag else .705 if bear else .397)
	oval(k,Vector3(r*.996,r*1.12,r*1.04),d.hide,d.sock)
	stem(k,ankle,r,r*(.77 if bear else .68),CREAM if type=="cow" and (s>0 or front) else d.sock,7)
	joint("Hoof",ankle,lower)
	var foot=ankle
	foot.y=width*(.366 if bear else .302)
	foot.z-=width*.23
	if bear:
		oval(foot,Vector3(width*.681,foot.y,width*.92),d.sock,d.hoof)
		for j in range(-2,3):
			var claw=foot+Vector3(.043*j,-foot.y*.1,-width*.722+.011*absf(j))
			stem(claw,claw+Vector3(.009*j,-.035,-.082),.018,.002,"977b57",5)
	else:
		stem(ankle+Y*.018,foot,r*.685,r*.821,d.sock)
		oval(ankle,Vector3(r*.789,r*.784,r*.788),d.sock)
		for j in [-1,1]:
			var toe=foot+Vector3(j*width*.171,0.,-.036)
			loft([[toe.z-width*.496,foot.y*.53,0.,.0,d.hoof,d.hoof,toe.x],
				[toe.z-width*.348,foot.y*.827,width*.153,foot.y*.88,d.hoof,d.hoof,toe.x],
				[toe.z+.034,foot.y,width*.177,foot.y,d.hoof,d.hoof,toe.x*.968],
				[toe.z+.071,foot.y,0.,0.,d.hoof,d.hoof,toe.x*.91]],7)

func tail():
	var p:Vector3=d.rear
	joint("Switch",p,body)
	if type=="bear":
		oval(p,Vector3(.072,.069,.087),d.hide)
		return
	var end=p+(Vector3(.0,-.334,.086) if type=="stag" else Vector3(0.,-.739,.141) if type=="cow" else Vector3(.0,-.274,.116))
	var bend=p.lerp(end,.35)+Z*.058
	stem(p,bend,.044,.025,d.hide)
	stem(bend,end,.026,.014,d.mane)
	oval(end+Y*.01,Vector3(.042,.133 if type=="cow" else .064,.042),d.mane,d.sock)
	if type=="cow":
		for j in range(-2,3):feather(end,end+Vector3(.024*j,-.197+.02*absf(j),-.017),X*.032,Z,d.sock,SOOT)

func skull():
	var bear=type=="bear"
	var boar=type=="boar"
	var stag=type=="stag"
	var p:Vector3=d.head
	var muzzle:Vector3=d.nose
	neck=joint("Nape",d.neck,body)
	var r=.287 if bear else .148 if boar else .114 if stag else .203
	stem(d.neck,p,r*1.337,r*.82,d.mane if bear or stag else d.hide,10)
	if stag or type=="cow":
		var a=d.neck+Vector3(.0,.182,.04)
		stem(a,p+Y*.045,r*.802,r*.402,d.hide,8)
		var b=d.neck-Y*(.22 if stag else .295)
		stem(p-Y*.059,b,r*.487,r*.567,d.belly if stag else d.mane)
		for i in 9:
			var q=p.lerp(d.neck,.107*i)
			var end=q+Vector3(.0,-.13-i*.023,-.061)
			feather(q,end,Z*.062,-X,d.mane,d.belly if stag else d.mane)
	elif boar:
		oval(p+Z*.024,Vector3(.168,.194,.224),d.mane,d.hide)
	if bear:
		oval((p+d.neck)*.5,Vector3(.321,.287,.351),d.hide,d.mane)
	face=joint("Head",p,neck)
	var width=.221 if bear else .146 if boar else .113 if stag else .159
	var nose_width=width*(.467 if bear else .588 if boar else .684)
	var crown=Vector3(width,width*(.962 if bear else 1.222),width*1.26)
	oval(p,crown,d.hide,d.mane,10,7)
	var track=[]
	var hair=d.snout if bear else "584434" if boar else d.flank
	var jaw=d.belly if stag or type=="cow" else d.mane
	# Each section is a cross-section of the bridge, lips and cheek.
	# Vertex tint builds the blaze right into the coat on the nose.
	for row in [[.948,.80,.021],[.83,.843,.0],[.73,.708,.04],[.57,.679,.064],[.393,.862,.094],[.258,.959,.094],[.125,.902,.15],[.0,.839,.17]]:
		var u=row[0]
		var q=p.lerp(muzzle,u)
		var span=width*row[1]
		if u>.728:span=lerpf(span,nose_width,(u-.728)/.221)
		track.append([q.z,q.y+row[2]*width,span*.98,span*(1.025 if bear or boar else 1.081),hair if u>.505 else d.hide,jaw])
	loft(track,12)
	if stag or type=="cow":
		var previous=[]
		for i in track.size():
			var line=track[i]
			var a=Vector3(0.,line[1]+line[3]+.001,line[0])
			var spread=width*([.078,.114,.124,.174,.235,.29,.334,.201][i] if type=="cow" else [.0,.018,.03,.077,.125,.166,.185,.072][i])
			var side=a+Vector3(spread,-.268*spread,0.)
			var other=Vector3(-side.x,side.y,side.z)
			if i:
				panel(previous[0],previous[1],side,a,Y,CREAM)
				panel(previous[0],previous[2],other,a,Y,CREAM)
			previous=[a,side,other]
	var j1=p.lerp(muzzle,.57)-Y*width*.437
	var j2=muzzle-Y*nose_width*.541+Z*nose_width*.63
	oval(j2,Vector3(nose_width*.895,nose_width*.635,nose_width*.832),jaw,d.mane,9,5)
	stem(j1,j2,width*.396,nose_width*.457,jaw,8)
	oval(j1,Vector3(.423,.395,.51)*width,jaw,d.mane)
	for s in [-1.,1.]:
		var lip=muzzle+Vector3(s*nose_width*.714,-nose_width*.403,.0)
		stem(lip,muzzle+Vector3(s*nose_width*.81,-nose_width*.361,nose_width*.982),.005,.001,SOOT,5)
	var end=SOOT if stag or bear else d.snout
	oval(muzzle,Vector3(nose_width*1.07,nose_width*.813,nose_width*.756),end,SOOT if bear else end,9,5)
	if boar:
		stem(muzzle-Z*.015,muzzle-Z*.075+Y*.012,.082,.074,"93665b",10)
	for s in [-1.,1.]:
		var f=muzzle+Vector3(nose_width*.407*s,nose_width*.162,-.071 if boar else -.59*nose_width)
		oval(f,Vector3(.17,.215,.167)*nose_width,"211e20")
		var iris=p+Vector3(s*width*(.75 if not bear else .6),width*.168,-width*(.772 if not bear else .939))
		var brow=iris+Y*width*.214-X*s*.016
		oval(brow,Vector3(.127,.135,.423)*width,d.flank if not boar else d.mane,d.hide,7,4)
		oval(iris,Vector3.ONE*width*.193,d.mane,SOOT,8,5)
		eye(iris+Vector3(.82*s,.02,-.54)*width*.148,width*(.113 if bear else .132))
		if boar:tusk(s,muzzle)
		if antlers:horn(s,p)
		if type=="cow":crescent(s,p)
	for s in [-1.,1.]:
		var base=p+Vector3(.79*s,.59,.261)*width
		joint("EarL" if s<0. else "EarR",base,face)
		if bear:
			var ear=base+Vector3(.019*s,.039,.016)
			oval(ear,Vector3(.077,.088,.05),d.hide)
			oval(ear-Z*.023,Vector3(.052,.065,.037),d.sock)
		else:
			var tip=base+Vector3(.137*s,.139 if stag else .011 if not boar else .164,.111 if stag else .067)
			var span=Vector3(.025 if boar else .039,-.042*s,.028)
			var m=(base+tip)*.5
			stem(base,m,.031,.046,d.hide,7)
			stem(m,tip,.049,.002,d.flank,7)
			var inset=Vector3(.01*s,0.,-.046)
			panel(base-Z*.026,m+span+inset,tip,m-span+inset,-Z,"9b6656" if not stag else "b3926f")

func tusk(s,p):
	var a=p+Vector3(.043*s,-.059,.114)
	var b=a+Vector3(.093*s,.049,-.035)
	var c=b+Vector3(.04*s,.11,-.03)
	stem(a,b,.025,.019,"c9ad74",6)
	stem(b,c,.016,.001,CREAM,6)

func crescent(s,p):
	var a=p+Vector3(.086*s,.121,.02)
	var b=a+Vector3(.125*s,.036,.01)
	stem(a,b,.043,.029,"b59671")
	stem(b,b+Vector3(.084*s,.097,-.075),.029,0.,CREAM)

func horn(s,p):
	# The beam sweeps backwards, with a forward brow tine,
	# branched crown and pale worn tips on a mature stag.
	var a=p+Vector3(.061*s,.065,.007)
	var branch=[a]
	for pt in [[.058,.165,.056],[.116,.279,.24],[.169,.338,.403],[.29,.436,.58],[.357,.508,.739]]:
		branch.append(a+Vector3(pt[0]*s,pt[1],pt[2]))
	for i in range(1,branch.size()):
		stem(branch[i-1],branch[i],.036-i*.0051,.031-i*.0054 if i<5 else .0,"a1845f" if i<4 else "d2bb8e",7)
	for row in [[1,.056,.18,-.174],[2,.031,.281,-.123],[3,.092,.289,-.066],[4,.048,.193,-.018],[4,-.065,.133,.145]]:
		var start=branch[row[0]]
		var end=start+Vector3(s*row[1],row[2],row[3])
		var elbow=start.lerp(end,.44)+Vector3(.031*s,.0,.027)
		stem(start,elbow,.019,.012,"af9063")
		stem(elbow,end,.012,.0,"dcc797")
