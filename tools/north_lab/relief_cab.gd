extends "res://coast_sites.gd"
# Two-ended inspection car. The shell, both control stands and the
# carriage all stay in track coordinates when the driver changes ends.
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
var paint
var side
var shade
var tread
var stripe
var panes
var elapsed=.0
var bulb_glass
var tires=[]
var fronts=[]
var staff
var body
var run
var joint
var bell
var active_end=0
var call_time=.0

func run_sound(tag,reach,unit,loop=false):
	var player=AudioStreamPlayer3D.new()
	player.bus=preload("res://north_options.gd").AUDIO.air
	player.stream=AudioStreamOggVorbis.load_from_file("res://sfx/call."+tag+".1.ogg")
	player.stream.loop=loop
	player.name=tag
	player.max_distance=reach;player.unit_size=unit;player.max_db=-9.
	player.volume_db=-67.
	p.add_child(player)
	player.position=Y*.756
	return player

func assemble(g,i):
	p=Props.new();p.name="LineCar0"+str(6+i)
	g.zone.add_child(p);p.setup(g.zone)
	palette(g.zone,i)
	paint=g.zone.surf("8c3930" if i==0 else "275760","enamel")
	side=g.zone.surf("68302b" if i==0 else "214448","steel")
	shade=g.zone.surf("1c2424","steel")
	tread=g.zone.surf("988d7e","steel")
	stripe=g.zone.surf("e6d8b7","enamel")
	panes=StandardMaterial3D.new()
	panes.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	panes.albedo_color=Color(.176,.234,.241,.179)
	panes.roughness=.23;panes.metallic=.27
	bulb_glass=g.zone.surf("fff5d3","",true)
	chassis()
	coach(i)
	for sign_ in [-1.,1.]:end_panel(sign_,i)
	crew(i)
	p.finish()
	for layer in p.get_children():
		if layer is MultiMeshInstance3D and layer.material_override==panes:layer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# This is a stop obstacle, never a moving platform. Physics must
	# see the same nose immediately after a spawn, warp or save restore.
	body=StaticBody3D.new()
	body.set_meta("surface","metal")
	p.add_child(body)
	var c=CollisionShape3D.new()
	body.add_child(c);c.shape=BoxShape3D.new()
	c.shape.size=Vector3(2.535,3.055,7.156)
	c.position=Y*1.811
	run=run_sound("draisine",197.,17.,true)
	joint=run_sound("fishplate",129.,13.)
	bell=run_sound("barrier",180.,24.)

func chassis():
	box(0,.824,0,2.47,.235,6.847,shade)
	box(0,.532,0,1.472,.449,1.946,iron)
	for j in [-1.,1.]:
		box(1.205*j,.839,.0,.096,.159,6.87,iron)
		box(.907*j,.509,-.074,.319,.415,1.188,ink)
		for k in 8:box(1.075*j,.498,-.493+.11*k,.052,.312,.04,tread)
		for k in [-1.,1.]:
			box(j*1.116,.58,1.327*k,.266,.467,.114,iron)
			for l in 2:box(j*1.171,.383+l*.207,1.337*k,.361,.048,.508,tread)
	for k in [-1.,1.]:
		var z=k*2.206
		p.tube(Vector3(.0,.455,z),.105,2.127,ink,false,X)
		for j in [-1.,1.]:
			var t=Props.new()
			p.add_child(t);t.setup(p.zone);t.position=Vector3(j*.76,.455,z)
			t.tube(Vector3.ZERO,.36,.151,tread,false,X)
			t.tube(-j*X*.061,.379,.045,ink,false,X)
			t.tube(j*X*.093,.308,.055,shade,false,X)
			for i in 3:
				t.bucket(iron).append(Transform3D(Basis(X,PI*i/3.).scaled_local(Vector3(.055,.489,.067)),j*X*.14))
			t.tube(j*X*.165,.106,.174,tread,false,X)
			t.finish();t.set_process(false);tires.append(t)
			box(j*1.025,.489,z,.138,.233,.257,side)
			for r in 3:box(j*1.068,.62+r*.062,z,.118,.039,.487+r*.18,iron)

func coach(i):
	# The middle bay carries sealed tins, water and linen behind louvres.
	box(.0,1.,.0,2.452,.146,6.77,side)
	box(.0,2.094,.0,2.256,2.167,3.408,paint)
	box(0.,3.137,.0,2.476,.16,6.866,iron)
	box(0.,3.248,.0,2.075,.154,6.696,tread)
	box(0.,3.328,.0,1.848,.018,6.42,frost)
	for j in [-1.,1.]:
		box(1.19*j,1.43,0,.104,.96,6.659,paint)
		box(1.19*j,2.969,0,.105,.261,6.706,paint)
		box(1.245*j,1.746,0,.03,.183,6.648,stripe)
		box(1.245*j,1.548,0,.031,.045,6.648,stripe)
		box(1.239*j,3.112,0,.067,.049,6.913,shade)
		for k in [-1.,1.]:
			box(1.16*j,2.386,k*2.591,.021,.963,1.448,panes)
			box(1.158*j,2.41,k*2.902,.133,.954,.103,stripe)
			box(1.155*j,2.39,k*1.782,.155,1.07,.221,paint)
			box(1.141*j,2.41,k*1.23,.15,.996,.816,side)
			box(1.213*j,2.439,k*1.276,.034,.728,.615,window)
			for r in [-1.,1.]:
				var q=k*1.248+r*.46
				box(j*1.248,1.961,q,.043,1.94,.041,shade)
				box(j*1.313,1.644,q,.044,.953,.04,tread)
				for h in [1.2,2.1]:box(1.27*j,h,q,.119,.046,.05,tread)
			box(1.278*j,1.923,k*1.503,.064,.05,.188,stripe)
			# Cab mirror and step.
			p.strut(Vector3(j*1.195,2.802,k*3.091),Vector3(j*1.426,2.642,k*3.061),.034,iron)
			box(j*1.426,2.526,k*3.064,.152,.263,.07,ink,"",.331*j*k)
		box(j*1.201,2.32,.0,.123,.989,1.52,side)
		for r in 8:box(j*1.261,2.072+r*.081,0.,.054,.048,1.321,iron)
		p.sign_text("ПУТЬ   0"+str(i+6),Vector3(j*1.259,1.269,.0),.196,"ebdfbd",j*PI/2.)
	box(0.,3.391,.0,1.26,.206,1.4,shade)
	for r in 9:box(.0,3.532,-.599+.15*r,1.33,.104,.053,tread)
	p.tube(Vector3(-.8,3.572,.356),.074,.508,iron)
	p.tube(Vector3(-.8,3.844,.356),.125,.062,shade)

func end_panel(sign_,i):
	# Faceted nose, open cab windows, diagonal wiper blades.
	var u=sign_
	var frame=Basis(X,-u*.159)
	box(0.,1.462,3.306*u,2.349,.919,.288,paint)
	box(0.,1.746,3.459*u,2.333,.184,.035,stripe)
	box(0.,1.554,3.461*u,2.35,.032,.039,stripe)
	box(0.,2.959,3.279*u,2.417,.295,.228,paint)
	box(0.,3.091,3.413*u,2.392,.071,.168,iron)
	box(0.,1.882,2.99*u,2.276,.121,.605,shade)
	box(0.,1.979,3.401*u,2.351,.083,.103,side)
	box(0.,.912,3.487*u,2.532,.224,.191,side)
	box(0.,.706,3.43*u,2.291,.19,.177,iron)
	box(0.,.694,3.63*u,.286,.168,.361,ink)
	box(0.,1.291,3.469*u,1.012,.335,.074,side)
	p.sign_text("Л - 0"+str(6+i),Vector3(.0,1.273,3.523*u),.218,"f4eacb",PI if u<0. else .0)
	for j in [-1.,.0,1.]:
		p.bucket(stripe if j!=.0 else side).append(Transform3D(frame.scaled_local(Vector3(.139,.925,.156)),Vector3(j*1.119,2.385,3.364*u)))
	p.bucket(panes).append(Transform3D(frame.scaled_local(Vector3(2.287,.957,.019)),Vector3(.0,2.403,3.338*u)))
	var lights=Node3D.new()
	p.add_child(lights)
	for j in [-1.,1.]:
		p.strut(Vector3(.572*j,1.998,3.47*u),Vector3(.272*j,2.582,3.37*u),.028,ink)
		p.strut(Vector3(.19*j,2.719,3.347*u),Vector3(.535*j,2.158,3.453*u),.04,shade)
		p.tube(Vector3(.914*j,1.311,3.455*u),.17,.148,shade,false,Z)
		p.tube(Vector3(.914*j,1.311,3.536*u),.115,.026,beacon_red,false,Z)
		p.tube(Vector3(.914*j,1.311,3.569*u),.122,.031,bulb_glass,false,Z)
		p.get_child(-1).reparent(lights,false)
		p.tube(Vector3(.813*j,.862,3.613*u),.163,.209,ink,false,Z)
		p.tube(Vector3(.813*j,.862,3.742*u),.189,.05,iron,false,Z)
		box(j*1.161,.72,3.494*u,.074,.376,.165,stripe)
	p.tube(Vector3(0.,2.974,3.45*u),.143,.214,shade,false,Z)
	p.tube(Vector3(0.,2.974,3.574*u),.115,.042,bulb_glass,false,Z)
	p.get_child(-1).reparent(lights,false)
	var beam=SpotLight3D.new()
	lights.add_child(beam)
	beam.position=Vector3(.0,2.98,3.728*u)
	beam.light_color=Color("ffe1ab");beam.spot_range=36.;beam.spot_angle=28.
	beam.rotation=Vector3(-.161,PI if u>0. else .0,.0)
	beam.distance_fade_enabled=true;beam.distance_fade_begin=112.;beam.distance_fade_length=46.
	fronts.append([lights,beam])

func crew(i):
	staff=preload("res://cab_driver.gd").new().model("Dmitri" if i==0 else "Leon")
	p.add_child(staff)
	for j in [-1.,1.]:
		box(.404*j,1.651,j*2.182,.523,.844,.122,shade)
		box(.404*j,1.343,j*2.436,.534,.16,.53,iron)
		box(0.,2.239,j*1.747,.895,.839,.046,slate)
		p.lamp(Vector3(.0,2.883,2.539*j),"ffe3ae",2.63,.91,.12)

func align(g,place,axis,r):
	p.transform=Transform3D(Basis.looking_at(axis,Y),place)
	body.force_update_transform()
	if active_end!=r.dir:
		active_end=r.dir
		staff.rotation.y=.0 if r.dir>0 else PI
		fronts[0][0].visible=r.dir>0
		fronts[1][0].visible=r.dir<0
	var head=fronts[0 if r.dir>0 else 1][1]
	head.light_energy=lerpf(23.,.62,smoothstep(.02,.72,g.zone.shift.daylight))
	if place.distance_squared_to(g.pawn.position)<2916.:
		for t in tires:t.rotation.x=fposmod(-r.s/.36,TAU)

func hush():
	for s in [run,joint,bell]:
		if is_instance_valid(s):s.stop()

func release():
	hush()
	for s in [run,joint,bell]:s.stream=null
	p.free();p=null

func audio(g,r,dt,signal_at):
	var dist=g.pawn.position.distance_to(p.position)
	elapsed+=dt
	if dist<49.:
		var look=staff.get_node("Look")
		look.rotation.y=lerp_angle(look.rotation.y,.053*sin(elapsed*1.206)+(.91*sin(elapsed*.818) if r.rest>1. else .0),minf(dt*3.2,1.))
		look.rotation.x=-.028-.035*cos(elapsed*1.28)
		staff.position.y=.0056*sin(elapsed*2.013)+.004*minf(1.,r.v/8.)*sin(r.s*.376)
	if dist>204. or g.frozen or g.inspection or g.play.atlas:
		hush();return
	var indoor=10. if g.motor.seat>=0 else 8.*g.region.fauna.calls.indoors
	var weight=clampf(r.v/14.,.0,1.)
	run.pitch_scale=.828+.281*weight
	run.volume_db=move_toward(run.volume_db,-21.+6.*weight-indoor-34.*smoothstep(88.,196.,dist),dt*76.)
	if dist<196. and not run.playing:run.play()
	if r.v>1.4 and dist<116. and (r.last_joint<.0 or absf(r.s-r.last_joint)>16.8):
		r.last_joint=r.s
		joint.pitch_scale=.891+weight*.181
		joint.volume_db=-16.5-indoor
		joint.play()
	call_time=maxf(.0,call_time-dt)
	if signal_at!=Vector3.INF:
		bell.global_position=signal_at
		bell.volume_db=-14.-indoor
		if call_time<=0.:
			bell.play();call_time=4.26
	elif bell.playing:bell.stop()
