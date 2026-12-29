extends "res://motor_parts.gd"
# A service wall in local metres. All non-moving parts of each appliance
# share the project's mapped steel; a return visit reuses the cached mesh.
const RED="934331"
const IVORY="d5ccaf"
const DARK="242d2d"
const GREEN="486762"
const OCHRE="cd984b"

static func hang(host,id,at,yaw,extent=38.):
	var zone=host.zone
	if not zone.has_meta(id):
		var model=new()
		model.begin()
		match id:
			"air_reel": model.reel()
			"shop_dial": model.clock_face()
			"shop_minute": model.block(Y*.085,Vector3(.013,.229,.007),DARK)
			"shop_hour": model.block(Y*.057,Vector3(.021,.161,.006),RED)
			"shop_fuse": model.fuses()
		model.finish(zone,"steel",.82)
		zone.set_meta(id,model.mesh)
	var visual=MeshInstance3D.new()
	visual.name=id
	visual.mesh=zone.get_meta(id)
	visual.position=at
	visual.rotation.y=yaw
	visual.visibility_range_end=extent
	visual.layers|=preload("res://impacts.gd").SURFACE_LAYER
	visual.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(visual,true)
	return visual

func clock_face():
	turn(Vector3.ZERO,Z,[[.238,-.013],[.247,.016],[.24,.069],[.229,.082],[.214,.082],[.208,.07],[.0,.07]],
		[DARK,GREEN,ALLOY,GREEN,BLACK,IVORY],40)
	for i in 60:
		var basis=Basis(Z,TAU*i/60.)
		var major=i%5==0
		block(basis.y*(.180 if major else .19)+Z*.071,Vector3(.011 if major else .004,.037 if major else .013,.002),DARK,basis)
	can(Z*.088,Z,.017,.027,COPPER,10)

func fuses():
	block(Vector3.ZERO,Vector3(.528,.703,.107),DARK)
	block(Z*.047,Vector3(.504,.679,.05),GREEN)
	for x in [-.208,.208]:
		for y in [-.29,.29]:can(Vector3(x,y,.077),Z,.012,.011,ALLOY,6)
	for i in 6:block(Vector3(-.094,.181+.016*i,.072),Vector3(.18,.007,.005),BLACK)
	for s in [-1.,1.]:
		var h=Vector3(s*.098,.0,.078)
		block(h,Vector3(.133,.133,.022),BLACK)
		can(h+Z*.026,Z,.059,.025,ALLOY,16)
		can(h+Z*.041,Z,.05,.013,IVORY,16)
		block(h+Vector3(.008,.008,.049),Vector3(.003,.051,.003),RED,Basis(Z,-.54*s))
		can(h-Y*.151+Z*.008,Z,.041,.02,DARK)
		can(h-Y*.151+Z*.025,Z,.027,.026,RED if s>0. else OCHRE)
		can(Vector3(.189,s*.209,.088),X,.022,.07,STEEL)
	block(Vector3(.189,.0,.112),Vector3(.029,.445,.034),DARK)
	block(Vector3(-.065,-.264,.075),Vector3(.25,.073,.007),IVORY)
	for i in 10:block(Vector3(-.146+.017*i,-.264,.081),Vector3(.005,.037 if i%3 else .024,.006),DARK)
	for x in [-.17,.17]:can(Vector3(x,.353,.017),Y,.035,.054,STEEL)

func reel():
	# Rolled outer edges, spokes and hub above a dangling hose and brass nozzle.
	block(-Y*.086-Z*.027,Vector3(.215,.312,.118),GREEN)
	can(Z*.091,Z,.123,.132,BLACK,18)
	for d in [.048,.156]:
		turn(Z*d,Z,[[.239,-.012],[.254,-.012],[.254,.011],[.24,.019],[.228,.011],[.218,.011],[.218,-.011],[.239,-.012]],
			[RED,RED,COPPER,RED,RED,DARK,DARK],24)
		for i in 6:
			var b=Basis(Z,TAU*i/6.)
			block(b.y*.14+Z*d,Vector3(.048,.176,.014),RED,b)
		can(Z*d,Z,.071,.025,RED,18)
		can(Z*(d+.017),Z,.039,.025,ALLOY,12)
		can(Z*(d+.034),Z,.021,.021,DARK,6)
	for i in 3:
		var cord=[]
		for j in 21:
			var a=TAU*j/20.
			cord.append(Vector3(.188*cos(a),.188*sin(a),.081+i*.025))
		pipe(cord,.014,BLACK)
	var tail=[Vector3(.188,0,.123),Vector3(.2,-.244,.112),Vector3(.228,-.642,.096),
		Vector3(.204,-.783,.111),Vector3(.151,-.861,.107),Vector3(.062,-.889,.095),
		Vector3(-.016,-.871,.082),Vector3(-.086,-.812,.075),Vector3(-.137,-.62,.086),
		Vector3(-.144,-.414,.086)]
	pipe(tail,.014,BLACK)
	var tip=tail[-1]
	can(tip,Y,.027,.086,COPPER)
	can(tip+Y*.064,Y,.017,.059,ALLOY)
	block(tip+Y*.019-Z*.086,Vector3(.096,.019,.171),GREEN)
	block(tip+Y*.019-Z*.151,Vector3(.12,.102,.035),GREEN)
	can(Vector3(-.042,.0,.207),Z,.008,.062,DARK)
	can(Vector3(-.103,.0,.24),X,.012,.133,ALLOY)
	can(Vector3(-.171,.0,.24),Z,.018,.068,DARK)
