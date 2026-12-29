extends "res://wild_surface.gd"
# All species face -Z. Use the same anatomy under the roof, on the wires,
# on a field foray and in a dive. Each new actor reuses packed surfaces.
const CREAM="e9dfc7"
const JET="141519"
const CROW=["28313c","20232b","303640","161920","262e39","171a1f","23242a","434c59","2b333c","313036"]
const COCK=["855132","745036","624536","ae5b33","13483e","caac6d","76583c","be9155","49312a","9c804b"]
const FINCH=["91674a","915b45","76614d","ce8258","526275","473f38","564b40","c9b998","382d2a","8c664c"]
const THRUSH=["766044","6a573d","584938","d5aa71","735b43","6e5338","544333","997748","453c33","a68865"]
var root:Node3D
var limb:MeshInstance3D
var plumage
var rook:bool
var cock:bool
var finch:bool
var small:bool
var crown:Vector3
var wing_span:float

func joint(key:String,at:Vector3,parent=null):
	if limb:limb.mesh=commit()
	var holder=parent if parent else root
	limb=MeshInstance3D.new()
	limb.name=key
	holder.add_child(limb)
	limb.owner=root
	pivot=at
	limb.position=at-holder.get_meta("anchor",O)
	limb.set_meta("anchor",at)
	begin(pigment)
	return limb

func build(actor,species):
	root=actor
	if not pigment:pigment=finish_map(true)
	rook=species=="rook"
	cock=species=="pheasant"
	finch=species=="finch"
	small=not (rook or cock)
	plumage=CROW if rook else COCK if cock else FINCH if finch else THRUSH
	crown=Vector3(.0,.376,-.173) if cock else Vector3(.0,.294,-.173) if rook else Vector3(.0,.273,-.137)
	wing_span=.485 if rook else .366 if cock else .281
	var chest=joint("Body",Y*.193)
	body()
	head(chest)
	train(chest)
	for s in [-1.,1.]:
		feet(s,chest)
		back(s,chest)
		wing(s,chest)
	distant()
	limb.mesh=commit()
	limb=null
	root.set_meta("species",species)
	root=null

func body():
	var p=plumage
	var mantle=[p[0],p[1],p[3]]
	var breast=[p[0],p[3],CREAM if small else p[3]]
	var rump=[p[2],p[2],CREAM if small else p[8]]
	var y=.0 if cock else .008 if small else -.015
	var bore=.95 if rook else 1.
	sections([[Vector3(.0,.238,-.222),.0,.0,p[1]],
		[Vector3(.0,.214,-.177),.069,.08,breast],
		[Vector3(.0,.203,-.128),.091*bore,.101+y,breast],
		[Vector3(.0,.194,-.068),.107*bore,.112+y,breast],
		[Vector3(.0,.194,.009),.11*bore,.109+y,mantle],
		[Vector3(.0,.198,.089),.093*bore,.081+y,mantle],
		[Vector3(.0,.207,.162),.066,.053,rump],
		[Vector3(.0,.219,.217),.035,.027,rump],
		[Vector3(.0,.223,.262),.0,.0,p[2]]],10,Z,156.)
	# Ink the markings on the actual breast facets. Every spot stays
	# inside its host triangle when viewed edge-on or during a peck.
	if cock or small and not finch:
		var tip=Vector3(.0,.238,-.222)
		var ink="703a20" if cock else "603d26"
		for k in 10:
			var l=Vector3(sin(TAU*k*.1)*.069,.214+cos(TAU*k*.1)*.08,-.177)
			var r=Vector3(sin(TAU*(k+1)*.1)*.069,.214+cos(TAU*(k+1)*.1)*.08,-.177)
			var n=(r-tip).cross(l-tip).normalized()
			if n.z>.0:n=-n
			for depth in [.48,.82]:
				var q=tip.lerp((l+r)*.5,depth)+n*.0007
				var axis=(r-l)*(.16*depth if cock else .117*depth)
				var d=((l+r)*.5-tip)*.094
				patch([q-axis-d,q+d,q+axis-d,q-(d*.51 if cock else d*.94)],n,ink)

func head(chest):
	var h=crown
	var p=plumage
	joint("Head",h+Vector3(.0,-.061,.025),chest)
	if cock:
		sections([[h+Vector3(.0,-.147,.063),.043,.05,"8f4929"],
			[h+Vector3(.0,-.119,.044),.068,.062,"9f5630"],
			[h+Vector3(.0,-.101,.034),.065,.063,"214345"],
			[h+Vector3(.0,-.086,.029),.061,.059,"113731"],
			[h+Vector3(.0,-.083,.027),.062,.059,CREAM],
			[h+Vector3(.0,-.069,.023),.057,.052,CREAM],
			[h+Vector3(.0,-.067,.022),.056,.051,"1b363c"],
			[h+Vector3(.0,-.016,.006),.054,.053,"215245"]],10,O,219.)
	else:
		sections([[h+Vector3(.0,-.12,.077),.04,.051,p[3]],
			[h+Vector3(.0,-.077,.05),.072,.083,[p[3],p[1],p[0]]],
			[h+Vector3(.0,-.034,.029),.078,.076,[p[3],p[4],p[4]]],
			[h+Vector3(.0,.009,.018),.051,.053,p[4]]],9,O,181.)
	var colors=[p[4],p[4],"1c3639" if cock else p[3]]
	sections([[h-Z*.088,.0,.0,p[5]],[h-Z*.058,.049,.041,colors],
		[h-Z*.027,.065,.059,colors],[h+Y*.006,.069,.061,colors],
		[h+Z*.046,.06,.056,colors],[h+Z*.079,.0,.0,p[4]]],10,Z,196.)
	for s in [-1.,1.]:
		var n=Vector3(s,.194,-.345).normalized()
		var side=Vector3(.352*s,.086,.945)
		var q=h+Vector3(.063*s,.013,-.033)
		if cock:
			# Tapering crimson wattles and paired swept-back ear tufts.
			disc(q-n*.009,n,side,.051,.036,"7a1e16",0,10)
			disc(q-n*.006,n,side,.047,.033,"982c18",0,10)
			disc(q-n*.004+side*.021-Y*.014,n,side,.023,.027,"962515",0,8)
			for i in 3:
				var v=q+side*(.017+.009*i)-Y*(.018-.01*i)
				disc(v-n*.002,n,side,.0045,.003,"c54421",0,5)
			for k in 2:
				var a=h+Vector3(.026*s,.04,.007)
				var b=h+Vector3((.049-.018*k)*s,.066+.004*k,.126-.017*k)
				leaf(a,b,Vector3(.017,.011*s,.0),Y*.012,p[4],"193332")
		elif small:
			var light="ebe4c9" if finch else "e5bd83"
			var brow=q+Y*.016-n*.003
			patch([brow-side*.03,brow+Y*.009,brow+side*.067-Y*.012,brow+side*.042-Y*.013],n,light)
			disc(q-n*.002-Y*.014+side*.019,n,side,.025,.013,"76472e" if finch else "a88057",0,8)
		else:
			var tip=q+side*.043-Y*.046
			leaf(q-Y*.009,tip,side*.017,n*.005,"191d25","242831")
		disc(q,n,side,.013,.012,"3b2924" if not rook else "111317",0,8)
		disc(q+n*.0009,n,side,.0099,.0091,"dfa740" if cock else "575a5e" if rook else "775138",0,8)
		disc(q+n*.0019,n,side,.0066 if cock else .0083,.007,JET,0,8)
		disc(q+n*.0025+Y*.004-side*.004,n,side,.0026,.0024,"e1e2de",0,5)
	var length=.187 if rook else .125 if cock else .105
	var bill=h-Y*(.009 if rook else .014)
	var top="464852" if rook else "e2c47b" if cock else "8f674b" if not finch else "605647"
	var chin="20232b" if rook else "b89458" if cock else "99785d"
	sections([[bill-Z*.035,.024,.021,p[5]],[bill-Z*.066,.027,.023,[top,p[5],chin]],
		[bill-Z*(length*.813),.013,.012,[top,p[5],chin]],
		[bill-Z*length-Y*.012,.0,.0,p[5]]],7,Z,.0)
	for s in [-1.,1.]:
		var root_=bill-Z*.053+X*.026*s
		var tap=bill-Z*(length*.823)+X*.0129*s
		patch([root_,tap,bill-Z*length-Y*.012,tap-Y*.004,root_-Y*.006],X*s,JET)
		disc(root_-Z*.014+Y*.008,X*s,Z,.0053,.0026,JET,0,5)

func train(chest):
	var p=plumage
	joint("Train",Vector3(.0,.211,.15),chest)
	for i in range(-3,4):
		var a=Vector3(.0122*i,.204-.002*absf(i),.112)
		var b=Vector3(.033*i,.301-.012*absf(i),.735-.077*absf(i)) if cock else Vector3(.035*i,.196+.003*i,.484-.023*absf(i)) if rook else Vector3(.025*i,.215-.002*i,.369-.014*absf(i))
		var side=X*(.02 if cock else .023)
		var d=b-a
		var shade="81512c" if cock else p[8]
		var mid=a+d*.869
		patch([a-side*.56,a+side*.56,mid+side,b+side*.548,b-side*.596,mid-side],Y,shade)
		patch([a+Y*.002,mid+Y*.002,b+side*.168,mid-side*.823+Y*.001],Y,"936036" if cock else p[6])
		if cock:
			for j in range(1,8-abs(i)):
				var u=.081+j*.063/d.z
				var q=a+d*u+Y*.0023
				var width=side*(.575+.424*u)
				patch([q-width,q+width,q+width+d*.021,q-width+d*.021],Y,"573528")
		elif not rook:
			patch([mid-side,mid+side,b+side*.548+Y*.001,b-side*.596+Y*.001],Y,CREAM if finch else p[7])

func back(s,chest):
	var p=plumage
	joint("FoldL" if s<0 else "FoldR",Vector3(.081*s,.244,-.087),chest)
	var v=X*s
	sections([[Vector3(.063*s,.23,-.141),.0,.0,p[0]],
		[Vector3(.084*s,.228,-.085),.03,.051,[p[0],p[6],p[8]]],
		[Vector3(.099*s,.221,-.026),.028,.061,[p[0],p[6],p[8]]],
		[Vector3(.083*s,.213,.074),.031,.048,[p[6],p[7] if not rook else p[0],p[8]]],
		[Vector3(.054*s,.21,.169),.022,.029,p[6]],
		[Vector3(.04*s,.22,.261),.0,.0,p[8]]],7,Z,233.)
	for i in 5:
		var a=Vector3(s*(.105+.014*sin(.821*i)),.252-.018*i,-.021+.017*i)
		var b=Vector3(s*(.049+.009*i),.231-.0085*i,.3-.023*i)
		var side=Vector3(.003*s,.012,.0)
		leaf(a,b,side,v*.014,p[6] if i%2 else p[8],p[0])
	for i in 2:
		var a=Vector3(.114*s,.25-.014*i,-.038+.057*i)
		var b=Vector3(.123*s,.177,.034+.038*i)
		leaf(a,b,Z*.016,v*.013,p[7],"a86036" if cock else p[0])

func feet(s,chest):
	var thigh=Vector3(.046*s,.144,-.008)
	joint("L" if s<0. else "R",thigh,chest)
	var heel=Vector3(.057*s,.071,.024)
	var toe=Vector3(.056*s,.009,-.034)
	var c=plumage[9]
	sections([[thigh,.02,.028,plumage[3]],[thigh-Y*.041,.017,.022,plumage[8]],
		[heel,.009,.009,c],[toe,.006,.006,c]],5,-Y,.0)
	for j in [-1.,.0,1.]:
		var tip=toe+Vector3(.021*j,-.003,-.052+.013*absf(j))
		leaf(toe,tip,X*.004,Y*.004,c,plumage[8])
		patch([tip+Y*.001,tip+Z*.012,tip-Z*.006-Y*.005],Y,JET)
	leaf(toe,toe+Z*.031-Y*.005,X*.004,Y*.004,c,plumage[8])

func wing(s,chest):
	var p=plumage
	var pin=Vector3(.078*s,.243,-.093)
	var arm=joint("West" if s<.0 else "East",pin,chest)
	arm.hide()
	var span=wing_span
	var forward=pin+Vector3(s*.501*span,.014,-.058)
	var inner=pin+Vector3(.0,-.036,.228)
	var middle=forward+Vector3(.026*s,-.032,.246)
	var tip=pin+Vector3(span*s,-.027,.039)
	patch([pin,forward,middle,inner],Y,p[6])
	leaf(pin,forward,Z*.038,Y*.015,p[0],p[1])
	# Overlapping secondaries on the forearm, then articulate the wrist and
	# main fan separately. Each primary narrows into a fingered tip.
	for i in 6:
		var f=(i+.6)/6.
		var start=pin.lerp(forward,f)
		var end=inner.lerp(middle,f)+Z*(.054*sin(PI*f))+.021*s*X
		leaf(start,end,X*(.128*span),Y*.023,p[8],p[6])
		leaf(start-Y*.004,end,X*(.098*span),-Y*.019,p[6],p[7] if cock else p[8])
		leaf(start+Y*.004,start.lerp(end,.619)+Y*.018,X*(.127*span),Y*.02,p[0],p[7])
	joint("Fan",forward,arm)
	patch([forward,tip,middle],Y,p[8])
	for i in 8:
		var f=float(i)/7.
		var start=forward+Vector3(s*.123*span*f,.001,f*.028)
		var end=middle.lerp(tip,f)+Vector3(s*(.05+.067*sin(PI*f)),.012+.006*i,.057*sin(PI*f))
		var side=Vector3(.018*s*(1.-f),.0,.033)
		leaf(start,end,side,Y*.023,p[8],p[6])
		leaf(start-Y*.005,end-Y*.001,side*.835,-Y*.019,p[6],p[8])
		leaf(start+Y*.007,start.lerp(end,.509)+Y*.017,side*.952,Y*.019,p[0],p[7])

func distant():
	var far=joint("Far",O)
	far.hide()
	var p=plumage
	sections([[Vector3(.0,.221,-.224),.0,.0,p[3]],[Vector3(.0,.206,-.125),.078,.101,[p[0],p[1],p[3]]],
		[Vector3(.0,.186,.0),.116,.106,[p[0],p[6],p[3]]],[Vector3(.0,.202,.152),.071,.069,p[8]],
		[Vector3(.0,.209,.301),.0,.0,p[8]]],6)
	sections([[crown-Y*.144+Z*.07,.059,.06,p[1]],[crown-Y*.039+Z*.018,.063,.066,p[4]],
		[crown+Y*.018,.065,.065,p[4]],[crown+Y*.071,.0,.0,p[4]]],6,Y)
	for s in [-1.,1.]:
		if cock:disc(crown+X*s*.065,X*s,Z,.037,.027,"a8331e",0,5)
		patch([crown+X*s*.044+Y*.017,crown-Z*(.18 if rook else .124)-Y*.021,crown+X*s*.04-Y*.037],s*X,p[5])
		patch([Vector3(.012*s,.174,.116),Vector3(.078*s,.221,.172),Vector3(.069*s,.282 if cock else .203,.702 if cock else .449 if rook else .348)],Y,p[6])
	joint("Feet",O,far)
	for s in [-1.,1.]:
		var a=Vector3(.046*s,.129,-.01)
		var b=Vector3(.051*s,.074,.024)
		var c=Vector3(.052*s,.005,-.035)
		patch([a-Z*.017,a+Z*.017,b+X*s*.007,b-Z*.012],X*s,p[8])
		patch([b-X*.008,b+X*.008,c+Z*.007,c-Z*.007],X*s-Z,p[9])
	for s in [-1.,1.]:
		var a=Vector3(.078*s,.241,-.089)
		joint("West" if s<0. else "East",a,far)
		var b=a+Vector3(.52*wing_span*s,.017,-.045)
		var tip=a+X*s*wing_span+Z*.055
		var inner=a+Z*.214
		var aft=b+Vector3(.068*s,-.032,.271)
		patch([a,b,aft,inner],Y,p[6])
		patch([b,tip,aft],Y,p[8])
		for k in 4:
			var end=aft.lerp(tip,k*.333)+Vector3(.072*s,.021,.063)
			patch([b,end,end-Z*.053],Y,p[8])
