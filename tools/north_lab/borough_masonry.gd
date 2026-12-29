extends RefCounted
# A shop, house or outbuilding owns one mesh and one shared material.
# The last two index buffers keep the envelope and fenestration intact.
# Components use metres, with +Z facing the street.
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
enum {PLASTER,BRICK,CAST,TIN,PANE,BOARDS,FRAME,SHUTTER,PLINTH,SLATE,FLOOR,CEILING}
const PAINT=["b6b8ad","c1aa87","bbc0ac","a1a99e","c5b59e","a6afb3","c7c2b9","bea193","b2b1a5","a9a594","a4a698"]
const WOOD=["757d71","666959","807267","758486","898579","6f746d","735e4e","806951","4f5d56"]
const METAL=["6b6e6b","704f42","5f6d64","664036","626366","73746c","485460","684f41","555e5a"]
const CLAY=["ac785c","9b624c","9c795e","a5634e","a16f55","b49977"]
const TRIM=["c5bda7","d1ccba","a7a897","8d9285","c2c2af","d5cbbb","767770"]
const DOOR=["454d4b","484e52","5e4a3c","59594a","454e43","665146","784f40"]
const SHOP={
	"bakery":["c1a679","784938"],"pharmacy":["afb7ae","3e5f5c"],"hotel":["baac95","533936"],
	"market":["b8b8ae","505d63"],"post":["bda584","384c65"],"hardware":["b0b5a8","484941"],
	"canteen":["c7bcab","5a665d"],"grocer":["b3ae91","3d5246"],"watch":["929d9d","334452"],
	"workshop":["a19b8d","62413b"],"bar":["997665","4a3835"],"aid":["ceceba","72504b"],
	"quarry":["94877a","545653"],"farm":["b7a486","54614c"],"fruit":["bfb99d","58624d"],
	"medic":["c4c7b2","65564f"],"ranger":["867761","414c3f"],"tackle":["8c999b","384f5b"],
	"fish":["abb3b1","46616d"]
}
const MARKET_HEIGHT=3.74
const OPENING=1.92
var vertex=PackedVector3Array()
var normal=PackedVector3Array()
var coords=PackedVector2Array()
var channel=PackedVector2Array()
var paint=PackedColorArray()
var indices=PackedInt32Array()
var middle=PackedInt32Array()
var silhouette=PackedInt32Array()
var detail=0
var mode=PLASTER
var color:Color
var variant=.0
var along=X
var out=Z
var swatches={}
var finish:String
var wall:int
var roof:String
var roof_form:int
var edging:String
var trim:String
var jamb:String
var w:float
var d:float
var storeys:int
var wall_y:float
var fall:float
var salt:int
var seed_value:int
var street:bool
var open:bool
var random=RandomNumberGenerator.new()

func tone(surface:int,hex:String,hint:float=.0):
	mode=surface
	if not swatches.has(hex):swatches[hex]=Color(hex).srgb_to_linear()
	color=swatches[hex]
	variant=hint

func face(a:Vector3,b:Vector3,c:Vector3,e:Vector3,n:Vector3,corner:=Vector2.ZERO,extent:=Vector2.ZERO):
	var i=vertex.size()
	vertex.append(a);vertex.append(b);vertex.append(c);vertex.append(e)
	var id=Vector2(mode,variant)
	for j in 4:
		normal.append(n);channel.append(id);paint.append(color)
	var size=extent if extent!=Vector2.ZERO else Vector2(a.distance_to(b),a.distance_to(e))
	coords.append(corner);coords.append(corner+Vector2(size.x,.0));coords.append(corner+size);coords.append(corner+Vector2(.0,size.y))
	var order=PackedInt32Array([i,i+2,i+1,i,i+3,i+2]) if (b-a).cross(c-a).dot(n)>.0 else PackedInt32Array([i,i+1,i+2,i,i+2,i+3])
	indices.append_array(order)
	if detail<=1:middle.append_array(order)
	if detail==0:silhouette.append_array(order)

func pane(p:Vector3,wide:float,tall:float):
	var a=along*(wide*.5)
	var b=U*(tall*.5)
	face(p-a-b,p+a-b,p+a+b,p-a+b,out,Vector2.ZERO,Vector2.ONE)

# Cornice, masonry, mullion, counter. Hidden back faces are optional.
func beam(p:Vector3,width:float,height:float,depth:float,closed=true):
	var x=along*(width*.5)
	var y=U*(height*.5)
	var z=out*(depth*.5)
	face(p-x-y+z,p+x-y+z,p+x+y+z,p-x+y+z,out,Vector2(p.dot(along)-width*.5,p.y-height*.5))
	if closed:face(p+x-y-z,p-x-y-z,p-x+y-z,p+x+y-z,-out,Vector2(-p.dot(along)-width*.5,p.y-height*.5))
	face(p+x-y+z,p+x-y-z,p+x+y-z,p+x+y+z,along,Vector2(-p.dot(out)-depth*.5,p.y-height*.5))
	face(p-x-y-z,p-x-y+z,p-x+y+z,p-x+y-z,-along,Vector2(p.dot(out)-depth*.5,p.y-height*.5))
	face(p-x+y-z,p+x+y-z,p+x+y+z,p-x+y+z,U,Vector2(p.dot(along)-width*.5,p.dot(out)-depth*.5))
	face(p-x-y+z,p+x-y+z,p+x-y-z,p-x-y-z,-U)

func narrow(p:Vector3,width:float,height:float,depth:float):
	beam(p,width,height,depth,false)

func orient(dir:Vector3):
	out=dir;along=U.cross(dir)

func assemble(lot):
	salt=lot.seed
	seed_value=salt%217
	random.seed=salt
	w=lot.dim.x*.5;d=lot.dim.y*.5;open=lot.open
	street=lot.type=="walkup" or open
	edging=METAL[(salt/37)%METAL.size()]
	roof=METAL[(salt/749)%METAL.size()]
	roof_form=TIN if salt%5!=1 else SLATE
	trim=TRIM[(salt/579)%TRIM.size()]
	jamb=DOOR[(salt/76)%DOOR.size()]
	wall=PLASTER
	finish=PAINT[(salt/211)%PAINT.size()]
	var annex=lot.type=="shed"
	var utility=lot.type=="work" or annex
	var hip=lot.type=="hip" or (street and salt%4==0)
	var parapet=street and salt%3==1
	var timber=not street and (salt%4<2 or annex)
	if timber:
		wall=BOARDS;finish=WOOD[(salt/189)%WOOD.size()]
	elif salt%3==1 or utility:
		wall=BRICK;finish=CLAY[(salt/31)%CLAY.size()]
	storeys=1
	if lot.type=="walkup":storeys=2+salt%3
	elif open:
		finish=SHOP[lot.type][0];jamb=SHOP[lot.type][1]
		storeys=3 if lot.type=="hotel" else 2 if lot.type in ["watch","bar","post","bakery","grocer"] else 1
		if lot.type in ["quarry","workshop","market","hardware","aid"]:parapet=true
		if lot.type in ["tackle","ranger","farm","fruit"]:wall=BOARDS
		elif wall==BRICK:wall=PLASTER
	if lot.has("storeys"):
		storeys=lot.storeys
		if lot.use=="brick":wall=BRICK;finish=CLAY[(salt/31)%CLAY.size()]
		if lot.use=="depot":wall=BRICK;finish=CLAY[(salt/31)%CLAY.size()]
		if lot.use in ["tenement","corner"]:parapet=salt%4!=1
	wall_y=2.56 if annex else 4.47 if utility else MARKET_HEIGHT+(storeys-1)*3.16 if open else .165+3.16*storeys
	fall=.21 if parapet else minf(w,d)*random.randf_range(.325,.604) if not street else minf(w,d)*.305
	tone(PLINTH,"77746c")
	var foundation=lot.floor-lot.base
	beam(U*(-foundation*.5-.052 if open else -foundation*.5),2.*w+.135,foundation,2.*d+.135)
	if open:
		business(lot)
	else:
		tone(wall,finish)
		beam(U*(wall_y*.5),w*2.,wall_y,d*2.)
		tone(CAST,"8b877e")
		beam(U*.155,w*2.+.108,.31,d*2.+.108)
	if not annex:
		tone(FRAME,trim)
		beam(U*(wall_y-.087),w*2.+.233,.164,d*2.+.233)
		if street and storeys>=2:
			var band=MARKET_HEIGHT if open else 3.246
			tone(CAST,"a29b8c")
			beam(U*band,w*2.+.127,.263,d*2.+.127)
			tone(FRAME,trim)
			detail=1
			beam(U*(band+.178),w*2.+.245,.106,d*2.+.245)
			detail=0
	if parapet:flat_top()
	else:pitch(hip,annex)
	for dir in [Z,-Z,X,-X]:
		orient(dir)
		var half=w if dir.z!=0 else d
		var front=d if dir.z!=0 else w
		if utility:
			shed_face(dir,half,front,annex)
		else:
			street_face(dir,half,front,timber)
		if not annex:
			detail=2
			tone(FRAME,edging)
			narrow(along*(half-.337)+out*(front+.083)+U*(wall_y*.5+.128),.103,wall_y-.151,.115)
			for h in [1.1,wall_y-1.01]:
				narrow(along*(half-.337)+out*(front+.07)+U*h,.175,.065,.164)
			detail=0
	orient(Z)
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=vertex;a[Mesh.ARRAY_NORMAL]=normal;a[Mesh.ARRAY_COLOR]=paint
	a[Mesh.ARRAY_TEX_UV]=coords;a[Mesh.ARRAY_TEX_UV2]=channel;a[Mesh.ARRAY_INDEX]=indices
	var lods={}
	if middle.size()<indices.size():lods[.094]=middle
	if silhouette.size()<middle.size():lods[.287]=silhouette
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],lods)
	return mesh

func pitch(hip:bool,annex:bool):
	var e=.31 if annex else .434
	var a=w+e;var b=d+e
	var top=wall_y+fall
	var edge=wall_y-.085
	var ridge=maxf(.19,a-minf(a*.77,b*.884)) if hip else a
	tone(roof_form,roof)
	for s in [1.,-1.]:
		var l=Vector3(-a,edge,s*b)
		var r=Vector3(a,edge,s*b)
		var p=Vector3(-ridge,top,0.)
		var q=Vector3(ridge,top,0.)
		var normal_dir=Vector3(0.,b,s*(top-edge)).normalized()
		face(l,r,q,p,normal_dir,Vector2.ZERO,Vector2(a*2.,p.distance_to(Vector3(-ridge,edge,b))))
		# Hem, eaves and the soffit all have thickness at street level.
		tone(FRAME,edging)
		beam(Vector3(.0,edge-.084,s*b),a*2.+.016,.178,.13)
		tone(BOARDS,"685e53")
		face(l-U*.136,r-U*.136,r-s*Z*e-U*.136,l-s*Z*e-U*.136,-U)
		if hip:
			tone(roof_form,roof)
			var end_normal=Vector3(s*(top-edge),a-ridge,.0).normalized()
			var t=Vector3(s*ridge,top,.0)
			triangle(Vector3(s*a,edge,b),Vector3(s*a,edge,-b),t,end_normal)
			tone(FRAME,edging)
			beam(Vector3(s*a,edge-.083,.0),.12,.174,b*2.)
		else:
			tone(wall,finish)
			var low = wall_y-.001
			triangle(Vector3(s*w,low,-d),Vector3(s*w,low,d),Vector3(s*w,top-.025,0.),X*s)
			tone(FRAME,edging)
			for m in [-1.,1.]:
				var start=Vector3(s*a,edge,m*b)
				var end=Vector3(s*a,top,.0)
				face(start-U*.185,end-U*.185,end,start,s*X)
				face(start-U*.185,end-U*.185,end-U*.185-X*s*e,start-U*.185-X*s*e,-normal_dir)
			if fall>1.19:
				orient(X*s)
				detail=1
				var centre=out*(w+.028)+U*(wall_y+fall*.315)
				tone(FRAME,trim)
				narrow(centre,.98,.722,.069)
				tone(SHUTTER,"383a38")
				pane(centre+out*.047,.81,.556)
				detail=0
				orient(Z)
		tone(roof_form,roof)
	tone(FRAME,edging)
	beam(U*(top+.011),ridge*2.+.064,.127,.234)
	if annex:return
	var stack=X*w*(.54 if salt%2 else -.38)+Z*d*.205
	tone(BRICK,"976851")
	beam(stack+U*(top-.097),.678,2.262,.793)
	tone(CAST,"6a6860")
	beam(stack+U*(top+1.033),.857,.148,.913)
	detail=1
	tone(FRAME,"393934")
	for i in [-1.,1.]:beam(stack+U*(top+1.218)+Z*(.184*i),.225,.299,.245)
	detail=0

func triangle(a:Vector3,b:Vector3,c:Vector3,n:Vector3):
	var id=Vector2(mode,variant)
	var i=vertex.size()
	for v in [a,b,c]:
		vertex.append(v);normal.append(n);channel.append(id);paint.append(color)
	coords.append(Vector2.ZERO);coords.append(Vector2(a.distance_to(b),.0));coords.append(Vector2(.5*a.distance_to(b),c.distance_to((a+b)*.5)))
	var tri=PackedInt32Array([i,i+2,i+1]) if (b-a).cross(c-a).dot(n)>.0 else PackedInt32Array([i,i+1,i+2])
	indices.append_array(tri);middle.append_array(tri);silhouette.append_array(tri)

func flat_top():
	tone(CAST,"696862")
	beam(U*(wall_y+.032),w*2.+.098,.148,d*2.+.098)
	for s in [-1.,1.]:
		tone(PLASTER,finish)
		beam(U*(wall_y+.227)+X*(w*s-.126*s),.24,.351,2.*d)
		beam(U*(wall_y+.227)+Z*(d*s-.126*s),2.*w-.492,.351,.24)
		tone(FRAME,"87877f")
		beam(U*(wall_y+.419)+X*((w-.126)*s),.358,.094,2.*d+.082)
		beam(U*(wall_y+.419)+Z*((d-.126)*s),2.*w-.617,.094,.358)
	tone(CAST,"8c8881")
	var box=X*w*.47-Z*d*.31+U*wall_y
	beam(box+U*.726,2.18,1.44,1.46)
	tone(SHUTTER,"4a4d4c")
	beam(box+U*1.12+Z*.738,1.91,.649,.028)
	tone(FRAME,edging)
	beam(box+U*1.472,2.36,.103,1.61)

func street_face(dir:Vector3,half:float,front:float,timber:bool):
	var windows=clampi(floori(2.*half/(3.07 if street else 3.23)),2,8)
	var step_x=2.*half/windows
	var porch=windows/2
	if windows>3 and salt%2:porch-=1
	for level in range(1 if open else 0,storeys):
		var level_y=(MARKET_HEIGHT-.04+(level-1)*3.16) if open else .06+level*3.16
		for i in windows:
			var center=out*front+along*((i+.5)*step_x-half)+U*level_y
			if level==0 and dir==Z and i==porch:
				house_door(center)
				continue
			if dir!=Z and level==0 and (i+salt)%6==0:continue
			var balcony=street and dir.z!=0 and level>0 and (i+salt)%3==1 and step_x>2.64
			var wide=1.863 if street else 1.344 if timber else 1.516
			var high=2.186 if balcony else 1.568 if street else 1.396
			var offset=1.237 if balcony else 1.618
			window(center+U*offset,wide,high,(i+salt+13*level+(17 if dir==X else 7 if dir==-X else 33 if dir==-Z else 0))%51,timber)
			if balcony:
				tone(CAST,"888479")
				var ledge=center+out*.536+U*.103
				beam(ledge,2.526,.177,1.116)
				tone(FRAME,edging)
				beam(ledge+out*.524+U*.534,2.491,.765,.072)
				for side in [-1.,1.]:beam(ledge+along*(side*1.18)+U*.534,.073,.765,.991)
				tone(FRAME,"4a4940")
				detail=1
				beam(ledge+out*.524+U*1.118,2.505,.059,.065)
				for k in 6:beam(ledge+out*.524+along*(k*.468-1.17)+U*.997,.037,.253,.052)
				detail=0

func window(center:Vector3,wide:float,high:float,pattern:int,timber:bool):
	tone(FRAME,"373633")
	pane(center+out*.029,wide+.246,high+.251)
	tone(PANE,"989794",pattern)
	pane(center+out*.058,wide,high)
	tone(FRAME,trim)
	detail=1
	for side in [-1.,1.]:
		narrow(center+along*(side*(wide*.5+.04))+out*.077,.109,high+.218,.153)
		narrow(center+U*(side*(high*.5+.047))+out*.077,wide-.016,.098,.153)
	narrow(center+out*.095,.062,high,.073)
	tone(CAST,"a49d8b" if not timber else trim)
	narrow(center+out*.142-U*(high*.5+.144),wide+.382,.099,.312)
	detail=2
	tone(FRAME,trim)
	if high<2.:narrow(center+out*.089+U*(high*.244),wide,.053,.056)
	if timber:
		narrow(center+out*.125+U*(high*.5+.152),wide+.385,.092,.196)
		for side in [-1.,1.]:
			tone(BOARDS,jamb)
			narrow(center+out*.052+along*(side*(wide*.5+.307)),.281,high+.027,.09)
			tone(FRAME,"4a4641")
			for dh in [-.397,.397]:narrow(center+out*.111+along*(side*(wide*.5+.307))+U*dh,.277,.048,.037)
	elif not street:
		tone(CAST,trim)
		narrow(center+out*.082+U*(high*.5+.151),wide+.349,.116,.166)
	detail=0

func house_door(center:Vector3):
	tone(FRAME,"393932")
	narrow(center+out*.041+U*1.133,1.402,2.344,.092)
	tone(BOARDS,jamb)
	narrow(center+out*.101+U*1.134,1.118,2.17,.056)
	tone(FRAME,edging)
	beam(center+out*.622+U*2.486,2.116,.142,1.363)
	tone(CAST,"7a7870")
	beam(center+out*.437-U*.083,1.866,.226,.925)
	detail=1
	tone(FRAME,trim)
	for side in [-1.,1.]:
		narrow(center+out*.121+along*(side*.62)+U*1.128,.104,2.292,.125)
		beam(center+out*1.088+along*(side*.953)+U*1.21,.098,2.413,.095)
	tone(PANE,"716d63",float(salt%28))
	pane(center+out*.148+U*1.693,.798,.55)
	tone(FRAME,"a69870")
	beam(center+out*.177+U*1.014+along*.435,.154,.046,.092)
	detail=0

func shed_face(dir:Vector3,half:float,front:float,annex:bool):
	if dir==Z:
		var bays=1 if annex else clampi(floori(half*.46),1,4)
		var step_x=2.*half/bays
		var high=wall_y-.392
		var width=minf(2.65 if annex else 3.862,step_x-.569)
		for i in bays:
			var c=out*front+along*((i+.5)*step_x-half)+U*(high*.5+.017)
			tone(FRAME,"343433")
			narrow(c+out*.04,width+.272,high+.19,.096)
			tone(SHUTTER,edging)
			narrow(c+out*.091,width,high,.078)
			detail=1
			tone(FRAME,"3e3a36")
			narrow(c+out*.142+U*(high*.5+.038),width+.493,.16,.312)
			narrow(c+out*.157,.087,high,.068)
			if not annex:
				for k in 4:
					tone(PANE,"7f8281",k*3+2)
					pane(c+along*((k-1.5)*.819)+U*.72+out*.163,.694,.319)
			detail=0
	elif dir.x!=0 and not annex:
		var count=floori(half/1.84)
		for k in count:
			window(out*front+along*(((k+.5)*2./count-1.)*half)+U*2.847,2.325,1.072,k+22,false)

func business(lot):
	# Four load-bearing walls with a shopfront facing the street. The
	# wide panes, the opening and the physical wall pieces share dimensions.
	tone(wall,finish)
	var top=wall_y*.5
	beam(-Z*(d-.132)+U*top,w*2.,wall_y,.264)
	for s in [-1.,1.]:
		if lot.type in ["workshop","quarry"]:
			beam(X*(w-.132)*s+U*top,.264,wall_y,2.*d-.528)
		else:
			# Side lights start above the worktops. Continue the masonry
			# through the blank sections, including all upper storeys.
			var light=X*(w-.132)*s
			for k in [-1.,1.]:
				beam(light+Z*(d*.5+.938)*k+U*top,.264,wall_y,d-2.404)
			beam(light+U*.708,.264,1.416,4.28)
			beam(light+U*(top+1.448),.264,wall_y-2.896,4.28)
			tone(FRAME,jamb)
			for k in [-1.,1.]:
				beam(light+U*(2.156+k*.687),.297,.11,4.278)
				beam(light+U*2.156+Z*(2.096*k),.197,1.298,.081)
			for k in [-1.,0.,1.]:
				beam(light+U*2.156+Z*(k*1.048),.149,1.284,.069)
			tone(CAST,trim)
			beam(light+U*1.376,.492,.093,4.555)
			tone(wall,finish)
		tone(wall,finish)
		for p in [1.169,w-.562]:
			beam(Z*(d-.132)+U*1.308+X*(p*s),.418 if p==1.169 else 1.124,2.616,.264)
		var span=w-2.502
		var c=X*(w*.5+.127)*s+Z*(d-.132)
		beam(c+U*.282,span,.564,.264)
		tone(FRAME,jamb)
		beam(c+U*.601,span,.13,.342)
		beam(c+U*2.564,span,.146,.342)
		var count=ceili(span/1.71)
		for j in range(count+1):
			beam(c+U*1.571+X*((float(j)/count-.5)*span),.092,1.86,.184)
		detail=1
		beam(c+U*2.099,span,.064,.139)
		tone(CAST,"979385")
		beam(c+U*.546+Z*.108,span+.14,.123,.452)
		detail=0
		tone(wall,finish)
	# Door lintel clear height 2.48. Shop walls include the upper floors.
	beam(Z*(d-.132)+U*(wall_y*.5+1.308),w*2.,wall_y-2.616,.264)
	tone(FRAME,jamb)
	beam(Z*(d-.132)+U*2.547,2.096,.143,.34)
	for s in [-1.,1.]:beam(X*(.991*s)+Z*(d-.132)+U*1.251,.126,2.501,.345)
	tone(CEILING,"bebcaf")
	beam(U*(MARKET_HEIGHT-.124),w*2.-.535,.243,d*2.-.535)
	tone(FLOOR,"999384" if lot.type in ["quarry","hardware","workshop","ranger"] else "b1a999",1. if lot.type in ["bar","hotel","ranger","canteen"] else .0)
	beam(U*-.066,w*2.-.343,.132,d*2.-.343)
	# Raised enamel fascia, folded edge and rain hood.
	var fascia=Z*(d+.117)+U*3.08
	tone(FRAME,jamb)
	beam(fascia,w*2.-.417,.782,.195)
	tone(FRAME,trim)
	beam(fascia+U*.389,w*2.-.241,.059,.211)
	beam(fascia-U*.389,w*2.-.238,.057,.21)
	tone(TIN,edging)
	beam(U*2.594+Z*(d+.819),3.691,.121,1.71)
	tone(FRAME,"514e46")
	for s in [-1.,1.]:beam(X*(s*1.538)+U*2.983+Z*(d+1.478),.063,.673,.06)
	tone(CAST,"968f83")
	beam(Z*(d+.41)-U*.191,3.919,.257,1.068)
	beam(Z*(d+1.252)-U*.291,4.094,.241,.625)
