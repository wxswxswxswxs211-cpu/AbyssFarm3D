extends RefCounted
# One metre concrete parapet above the true walkable roof.
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const SQUARE=[Vector2(-8.5,-8.5),Vector2(8.5,-8.5),Vector2(8.5,8.5),Vector2(-8.5,8.5)]
const ELBOW=[Vector2(-10.5,-4.5),Vector2(-1.5,-4.5),Vector2(-1.5,-13.5),Vector2(10.5,-13.5),Vector2(10.5,13.5),Vector2(-10.5,13.5)]
var p
var body
var frame
var steel
var tar
var primer
var zinc
var cast_

func box(at,ext,mat,strong=false):
	p.bucket(mat).append(Transform3D(frame.basis.scaled_local(ext),frame*at))
	if not strong:return
	var cap=BoxShape3D.new()
	cap.size=ext
	var slot=body.create_shape_owner(body)
	body.shape_owner_add_shape(slot,cap)
	body.shape_owner_set_transform(slot,Transform3D(Basis.IDENTITY,at))

func fan(v):
	box(v+Y*.364,Vector3(.913,.739,.938),primer,true)
	box(v+Y*.778,Vector3(1.032,.122,1.04),steel)
	box(v+Y*.073,Vector3(1.16,.143,1.16),zinc)
	for k in [-1.,1.]:
		box(v+Z*.472*k+Y*.422,Vector3(.701,.446,.052),tar)
		for j in 4:box(v+Z*.507*k+Y*(.244+.116*j),Vector3(.732,.04,.05),steel)

func service(at):
	box(at+Y*1.377,Vector3(3.664,2.813,2.753),cast_,true)
	box(at+Y*2.797,Vector3(3.923,.172,2.943),steel)
	box(at+Y*2.924,Vector3(3.969,.126,3.004),zinc)
	box(at+Vector3(-.574,1.093,1.413),Vector3(1.154,2.293,.092),tar)
	box(at+Vector3(-.574,1.083,1.475),Vector3(1.026,2.136,.041),primer)
	box(at+Vector3(-.238,1.097,1.543),Vector3(.182,.063,.102),steel)
	box(at+Vector3(.841,1.924,1.418),Vector3(.853,.638,.104),tar)
	for j in 6:box(at+Vector3(.841,1.68+.101*j,1.484),Vector3(.863,.041,.064),zinc)

func install(props,pose,kind,serial,h):
	p=props
	frame=pose.translated_local(Y*(h-1.))
	steel=p.zone.surf("524e4a","steel")
	tar=p.zone.surf("292728","roof")
	zinc=p.zone.surf("968d83","zinc")
	cast_=p.zone.surf("948879","concrete")
	primer=p.zone.surf(["844334","556165","74574a","6e524b"][serial%4],"steel")
	body=StaticBody3D.new();p.add_child(body);body.transform=frame
	body.set_meta("surface","stone")
	var path=ELBOW if kind<4 else SQUARE
	for i in path.size():
		var center=(path[i]+path[i-1])*.5
		var length=(path[i]-path[i-1]).abs()
		var at=Vector3(center.x,.487,center.y)
		var ext=Vector3(maxf(.183,length.x),1.,maxf(.183,length.y))
		box(at,ext,cast_,true)
		box(at+Y*.531,Vector3(ext.x+.072,.068,ext.z+.071),steel)
	if serial%4!=0:service(Vector3(-3.837,0.,-1.993 if kind<4 else -3.771))
	if kind<4:
		var at=Vector3(6.,0.,-8.)
		fan(at);fan(at-X*4.1)
		box(at-X*2.05+Y*.443,Vector3(3.32,.359,.38),primer,true)
		for x in [1.067,2.861]:box(at-X*x+Y*.441,Vector3(.075,.466,.458),steel)
		box(at+Z*4.52+Y*.305,Vector3(.4,.329,8.674),primer,true)
	if serial%5==3:return
	var at=Vector3(-4.514 if serial%2 else 3.886,0.,1.184)
	fan(at)
	var to=Vector3(.131,0.,1.184)
	var mid=(at+to)*.5
	box(mid+Y*.292,Vector3(absf(to.x-at.x),.316,.34),primer,true)
	for k in [-1.,1.]:box(mid+Y*.3+X*k*1.239,Vector3(.089,.386,.399),zinc)
	box(to+Y*.247,Vector3(.515,.562,.507),zinc)
