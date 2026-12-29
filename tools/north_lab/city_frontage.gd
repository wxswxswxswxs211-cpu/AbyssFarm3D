extends "res://borough_masonry.gd"
# Common masonry survey, with separate street treatments for the older
# brick terraces, corner houses, post-war stairs and ground-floor arcades.
# Store entrances share the physical opening of BoroughFittings.
var block:String
var plinth:float
var shop:String
var wear:String
var threshold:float
const SILLS=["bcb7a7","a59d90","b1a695","8e928c"]
const TRACERY=["d1cbbb","b7b5ab","c6bfae","858b89"]
const COLOURS=["425455","55443c","526164","6a443a","53615a","394952"]

func assemble(lot):
	block=lot.use
	shop=lot.type
	plinth=lot.floor-lot.base
	threshold=lot.get("stoop",.116)
	wear=COLOURS[(lot.seed/11)%COLOURS.size()]
	return super.assemble(lot)

func flat_top():
	super.flat_top()
	# Raised lift landing, a short flue and a sheet-metal rain cap.
	var a=-X*w*.431+Z*d*.275+U*wall_y
	if block=="tenement" or storeys>=4:
		tone(wall,finish)
		beam(a+U*1.076,2.939,2.13,2.28)
		tone(TIN,edging)
		beam(a+U*2.186,3.219,.145,2.611)
		detail=1
		tone(SHUTTER,"444641")
		narrow(a+U*.951+Z*1.168,.873,1.746,.087)
		tone(FRAME,"9b988b")
		narrow(a+U*1.888+Z*1.237,1.177,.092,.339)
		detail=0
	var f=U*wall_y-Z*d*.527-X*w*.173
	tone(BRICK,CLAY[(salt/367)%CLAY.size()])
	beam(f+U*.614,.947,1.174,.592)
	tone(CAST,"7c7b71")
	beam(f+U*1.231,1.128,.099,.732)
	detail=1
	tone(FRAME,"3a3a35")
	for s in [-.24,.0,.24]:beam(f+X*s+U*1.539,.158,.568,.185)
	if salt%3:
		var base=U*(wall_y+1.49)+X*w*.47-Z*d*.31
		beam(base+U*1.476,.057,3.094,.057)
		for i in 3:beam(base+U*(2.774-.353*i),1.701-.239*i,.038,.047)
	detail=0

func street_face(dir:Vector3,half:float,front:float,timber:bool):
	var period=3.526 if block in ["arcade","trade"] else 3.069 if block=="tenement" else 2.83
	var count=clampi(floori(2.*half/period+.32),2,8)
	var gap=half*2./count
	var porch=clampi(count/2-(1 if count%2==0 and salt%2 else 0),0,count-1)
	var decorated=dir.z!=.0 and block in ["corner","arcade","trade"]
	var gable=dir.z==.0
	var rise=MARKET_HEIGHT if open else 3.161
	var classic=block in ["brick","corner"] or (open and shop in ["hotel","post","bar"])
	var arcade=block=="arcade" and dir==Z
	# A masonry band along the shopfront. Keep it out of the actual glass.
	var base=out*front
	if not open:
		tone(PLINTH,SILLS[(salt/47)%4])
		narrow(base+out*.031+U*.335,half*2.-.059,.63,.12)
		detail=1
		tone(CAST,"87847b")
		narrow(base+out*.078+U*.664,half*2.-.034,.081,.217)
		detail=0
	if decorated:
		tone(CAST,trim)
		narrow(base+out*.077+U*(wall_y-.281),half*2.+.154,.175,.285)
		if classic or block=="arcade":
			for side in [-1.,1.]:
				var pilaster=base+along*((half-.751)*side)
				var from=rise+.249 if open else .184
				narrow(pilaster+out*.044+U*((wall_y+from)*.5),.365,wall_y-from-.482,.174)
				detail=2
				for k in 3:
					narrow(pilaster+out*.081+U*(wall_y-.672+.112*k),.42+.095*k,.099,.211+.046*k)
				detail=0
	if arcade:
		promote(base,half,count,gap,porch)
	for i in count:
		var c=base+along*((i+.5)*gap-half)
		var stair=(block=="tenement" and i==porch and dir==Z)
		if stair:
			tone(CAST,"87827a")
			narrow(c+U*(wall_y*.5),minf(2.258,gap-.268),wall_y-.583,.171)
		if not open and not arcade and i==porch and dir==Z:
			house_door(c+U*.058)
			if threshold>.23:
				tone(CAST,"7d7970")
				for k in ceili(threshold/.185)-1:
					beam(c+out*(1.085+k*.314)-U*(.191+k*.187),1.88,.264,.363)
		for level in range(1 if arcade or open or (i==porch and dir==Z) else 0,storeys):
			if gable and (block=="brick" and (i+salt)%2==0 or (i+salt+level*3)%5==0):continue
			var floor_y=MARKET_HEIGHT-.031+(level-1)*3.16 if open else level*3.16+.052
			var center=c+U*floor_y
			var deck=not gable and not stair and level>0 and (i+salt)%3==1 and gap>2.842 and block!="brick"
			if stair:
				casement(center+U*.653+out*.112,1.156,1.813,level+salt%41,false,false)
				continue
			var height=2.241 if deck else 1.863 if classic else 1.553
			var width=minf(gap-.846,1.549 if classic else 1.989)
			if decorated and (i==0 or i==count-1):width=minf(width,gap-1.741)
			var typ=(i+salt+7*level+(9 if dir==X else 17 if dir==-X else 23 if dir==-Z else 0))%51
			casement(center+U*(1.235 if deck else 1.683),width,height,typ,classic,deck)
			if deck:gallery(center,minf(gap-.191,2.699),typ)
			elif not gable and level>0 and typ%13==0 and gap>=2.915:
				detail=2
				var air=center+U*.454+along*.595
				tone(CAST,"bcb9a9")
				narrow(air+out*.174,.781,.464,.363)
				tone(SHUTTER,"646865")
				narrow(air+out*.368,.611,.385,.041)
				detail=0

func casement(c:Vector3,width:float,height:float,pattern:int,classic:bool,deck:bool):
	# The narrow return casts a real shadow at street distance. The last
	# LOD retains a dark reveal and sky reflection but drops the joinery.
	tone(FRAME,"393835")
	pane(c+out*.04,width+.327,height+.256)
	tone(PANE,"949286",pattern)
	pane(c+out*.069,width,height)
	detail=1
	tone(CAST,SILLS[(salt/51)%4])
	if not deck:narrow(c-U*(height*.5+.087)+out*.118,width+.361,.121,.261)
	if classic:
		tone(CAST,trim)
		narrow(c+U*(height*.5+.148)+out*.105,width+.456,.159,.24)
	tone(FRAME,TRACERY[(salt/698)%4] if pattern%5 else "7d7d74")
	for side in [-1.,1.]:
		pane(c+along*(width*.5+.063)*side+out*.101,.119,height+.215)
		pane(c+U*(height*.5+.054)*side+out*.101,width,.105)
	detail=2
	for side in [-1.,1.]:
		narrow(c+out*.099+along*side*(width*.5+.041),.092,height+.175,.091)
	narrow(c+out*.126,.058,height+.011,.065)
	if height>1.72:narrow(c+out*.119+U*(height*.244),width,.063,.058)
	if deck:narrow(c+out*.109-U*.648,width,.058,.072)
	if classic and pattern%4:
		tone(CAST,trim)
		narrow(c+U*(height*.5+.264)+out*.132,width+.618,.078,.299)
		narrow(c+U*(height*.5+.121)+out*.173,.224,.327,.113)
	detail=0

func gallery(c:Vector3,width:float,pattern:int):
	var slab=c+out*.534+U*.086
	tone(CAST,"8c887e")
	narrow(slab,width,.181,1.154)
	var rim=slab+out*.519
	tone(FRAME,wear)
	var filled=block=="tenement" or (salt+pattern)%4==0
	if filled:
		narrow(rim+U*.541,width-.059,.799,.082)
		detail=1
		for side in [-1.,1.]:beam(slab+along*side*(width*.5-.087)+U*.541,.077,.797,.997)
	tone(FRAME,"434744")
	beam(rim+U*1.143,width-.046,.079,.071)
	detail=1
	for side in [-1.,1.]:
		beam(slab+along*side*(width*.5-.072)+U*1.143,.062,.068,1.018)
		beam(rim+along*side*(width*.5-.072)+U*.614,.057,1.068,.054)
	detail=2
	if not filled:
		beam(rim+U*.278,width-.096,.052,.054)
		for i in 12:
			beam(rim+along*((i+.5)/12.-.5)*(width-.227)+U*.705,.028,.839,.028)
		for j in 2:
			for i in 5:
				beam(slab+along*(j-.5)*(width-.144)+out*(i-2)*.18+U*.697,.032,.827,.032)
	else:
		for i in 5:
			beam(rim+along*(i-2)*width*.187+U*1.04,.031,.186,.041)
	detail=0

func promote(base:Vector3,half:float,count:int,gap:float,porch:int):
	tone(FRAME,wear)
	narrow(base+U*2.876+out*.147,2.*half-.307,.485,.282)
	tone(CAST,trim)
	narrow(base+U*3.168+out*.204,2.*half-.147,.123,.463)
	for i in count:
		var mid=base+along*((i+.5)*gap-half)
		var wide=gap-.58
		if i==porch:
			house_door(mid+U*.057)
			continue
		if i==0 or i==count-1:
			wide-=.693
			mid+=along*(.294 if i==0 else -.294)
		var shade=(i+salt/3)%5
		tone(FRAME,"2d3332")
		narrow(mid+U*1.561+out*.08,wide+.196,2.143,.158)
		tone(PANE,"737471",float(41+i))
		pane(mid+U*1.561+out*.167,wide,1.944)
		tone(FRAME,edging)
		detail=1
		for j in 2:narrow(mid+U*1.561+out*.192+along*(j-.5)*wide*.338,.061,1.944,.067)
		narrow(mid+U*2.143+out*.189,wide,.047,.081)
		tone(CAST,trim)
		narrow(mid+U*.499+out*.176,wide+.326,.106,.394)
		detail=0
		if shade<2:
			var h=1.991 if shade==0 else .957
			tone(SHUTTER,"657071" if (salt/341)%2 else "7a776c")
			narrow(mid+U*(2.544-h*.5)+out*.265,wide+.082,h,.084)
			tone(FRAME,"403f3a")
			detail=1
			narrow(mid+U*(2.537-h)+out*.298,wide+.12,.075,.104)
			detail=0
		else:awning(mid+U*2.565+out*.23,wide+.294,.776)

func awning(at:Vector3,width:float,span:float):
	var edge=at+out*span-U*.283
	var pieces=ceili(width/.349)
	var step=width/pieces
	var n=(U*span+out*.283).normalized()
	detail=1
	for j in pieces:
		var a=along*(j*step-width*.5)
		var b=a+along*step
		tone(FRAME,wear if j%2 or salt%4==1 else "cbbfa4")
		face(at+a,at+b,edge+b,edge+a,n)
		face(edge+a,edge+b,at+b,at+a,-n)
		face(edge+a,edge+b,edge+b-U*.122,edge+a-U*.122,out)
	tone(FRAME,"373d3c")
	narrow(edge-U*.125,width+.042,.023,.027)
	detail=2
	for j in [-1.,1.]:
		var off=along*(width*.5-.063)*j
		var low=at+off-U*.815
		var end=edge+off-U*.058
		face(low-U*.028,low+U*.028,end+U*.028,end-U*.028,along*j)
		face(low+U*.028,low-U*.028,end-U*.028,end+U*.028,-along*j)
	detail=0

func business(lot):
	super.business(lot)
	if shop in ["bar","bakery","grocer","canteen"]:
		for side in [-1.,1.]:
			var mid=U*2.653+X*(w*.5+.313)*side+Z*(d+.089)
			awning(mid,w-3.183,1.084)
	if shop in ["hotel","market","post","pharmacy"]:
		for side in [-1.,1.]:
			var post=X*(w-.518)*side+Z*(d+.097)
			tone(CAST,"b8b3a3")
			beam(post+U*1.279,.631,2.599,.295)
			tone(PLINTH,"736e63")
			beam(post+U*.24,.726,.48,.381)
			tone(FRAME,trim)
			beam(post+U*2.516,.75,.221,.329)
	if shop=="hotel":
		for s in [-1.,1.]:
			var pier=X*1.518*s+Z*(d+1.451)
			tone(FRAME,"584e42")
			beam(pier+U*1.23,.118,2.601,.119)
			tone(CAST,trim)
			beam(pier+U*.214,.247,.552,.246)
			beam(pier+U*2.476,.228,.098,.232)
		tone(FRAME,"8f784e")
		beam(Z*(d+1.703)+U*2.509,3.933,.199,.132)
