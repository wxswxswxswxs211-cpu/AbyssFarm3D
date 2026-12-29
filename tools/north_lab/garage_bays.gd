extends "res://coast_props.gd"
# Independent streamed equipment. Removing a unit, saving, or returning
# to the port never creates a second motor or part on a trolley.
const Stock=preload("res://garage_spares.gd")
const Depot=preload("res://workshop_stock.gd")
const Details=preload("res://shop_line.gd")
const ELECTRIC=Vector3(-130.206,.013,-200.11)
const COUNTER=Vector3(409.54,.01,-53.42)
const JIB=Vector3(407.06,.016,-53.42)

static func fit(parent,z,west):
	var shop=new()
	parent.add_child(shop)
	shop.name="PartsTrolleys"
	shop.setup(z)
	preload("res://shop_slab.gd").install(shop,west)
	if west:
		shop.cart(0)
		shop.cabinet()
		shop.electrics()
	else:
		shop.cart(1)
		shop.cart(2)
		shop.hoist()
		shop.counter()
		shop.air_line()
	shop.finish()

func cart(i):
	var p=Stock.STANDS[i]-Vector3.UP*.785
	block(p+Vector3.UP*.397,Vector3(1.213,.763,.875))
	Depot.place(self,zone,"bay_cart",p,PI if i==0 else .0,float(i))

func cabinet():
	block(ELECTRIC+Vector3.UP*.459,Vector3(.752,.925,1.76))
	Depot.place(self,zone,"bay_electric",ELECTRIC,-PI*.5)
	lamp(ELECTRIC+Vector3(.045,1.32,-.057),Color("ecedda"),2.25,.696,.591)

func counter():
	block(COUNTER+Vector3.UP*.411,Vector3(2.675,.826,1.13))
	Depot.place(self,zone,"bay_spares",COUNTER)

func hoist():
	for s in [-1.,1.]:
		block(JIB+Vector3(s*.985,1.36,0.),Vector3(.143,2.72,.155))
	Depot.place(self,zone,"bay_jib",JIB)
	lamp(JIB+Vector3(.626,2.313,.371),Color("f9dfb4"),4.71,1.21,1.)

var minute_hand:MeshInstance3D
var hour_hand:MeshInstance3D
var wired_glass:StandardMaterial3D

func electrics():
	# West shed. The roller of the first-aid cabinet runs across the
	# wainscot at x -139.4 to -137.5. Keep all fittings clear of its rails.
	var zinc=zone.surf("777c74","zinc")
	var dark=zone.surf("343b39","steel")
	var ceramic=zone.surf("9aab9e","tile")
	var rail=zone.surf("7d553d","steel")
	box(Vector3(-135.6,1.51,-197.082),Vector3(12.75,1.22,.028),ceramic)
	box(Vector3(-135.6,2.145,-197.098),Vector3(12.75,.072,.063),zinc)
	for x in [-132.99,-131.03,-129.56]:
		box(Vector3(x,.86,-197.261),Vector3(.077,1.72,.088),rail)
		for h in [1.21,1.73]:box(Vector3(x,h,-197.261),Vector3(.049,.161,.16),zinc)
	var at=Vector3(-135.42,2.796,-197.084)
	Details.hang(self,"shop_dial",at,PI)
	minute_hand=Details.hang(self,"shop_minute",at-Vector3.BACK*.092,PI)
	hour_hand=Details.hang(self,"shop_hour",at-Vector3.BACK*.082,PI)
	Details.hang(self,"air_reel",Vector3(-132.815,2.779,-197.128),PI)
	Details.hang(self,"shop_fuse",Vector3(-131.975,2.604,-197.122),PI)
	for h in [3.16,3.227]:
		box(Vector3(-135.57,h,-197.127),Vector3(12.66,.039,.039),dark)
	for x in [-132.145,-131.805]:
		box(Vector3(x,3.068,-197.14),Vector3(.044,.215,.044),zinc)
	for i in 9:
		box(Vector3(-141.58+i*1.481,3.194,-197.132),Vector3(.051,.149,.054),zinc)
	# A task-light throw onto the distribution panel.
	lamp(Vector3(-132.016,2.758,-198.31),Color("e4dcc5"),2.27,.784,.51)

func air_line():
	var zinc=zone.surf("777c74","zinc")
	var dark=zone.surf("343b39","steel")
	var oxide=zone.surf("844333","enamel")
	var slate=zone.surf("67787a","oil")
	var white=zone.surf("9eaaa4","tile")
	# Dirty wired clerestories high above the maintenance doors. Opaque
	# panes on both sides preserve the solid weather and ballistics shell.
	wired_glass=slate.duplicate()
	wired_glass.emission_enabled=true
	wired_glass.emission=Color("9caeb5")
	wired_glass.emission_texture=slate.albedo_texture
	for wall in [394.16,439.84]:
		var s=signf(417.-wall)
		var inside=wall+s*.16
		for z in [-51.14,-38.86]:
			for side in [s,-s]:
				var center=Vector3(wall+side*.196,6.713,z)
				box(center,Vector3(.083,1.44,10.53),dark)
				box(center+Vector3.RIGHT*side*.057,Vector3(.042,1.323,10.39),wired_glass)
				for i in 11:
					box(center+Vector3(side*.091,0.,i*1.035-5.175),Vector3(.048,1.39,.057),slate)
				box(center+Vector3(side*.091,.147,0.),Vector3(.034,.047,10.47),slate)
				box(center+Vector3(side*.123,-.732,0.),Vector3(.241,.076,10.581),zinc)
		# Runs, sleeves and fixed points behind the overhead crane rails.
		for h in [4.913,5.219]:
			var line=Vector3(inside+s*.226,h,-45.)
			tube(line,.093 if h<5. else .122,26.42,oxide if h<5. else zinc,false,Vector3.BACK)
			for i in 6:
				var coupler=line+Vector3.BACK*(i*4.926-12.32)
				box(coupler,Vector3(.28,.292,.078),dark)
				box(coupler-Vector3(.13*s,.126,0.),Vector3(.456,.05,.071),zinc)
		for z in [-40.24,-50.07]:
			var outlet=Vector3(inside+.132*s,1.494,z)
			box(outlet+Vector3(0.,1.623,0.),Vector3(.075,3.485,.084),oxide)
			for k in [2.088,3.374,4.54]:box(Vector3(outlet.x,k,z),Vector3(.096,.048,.106),zinc)
			Details.hang(self,"air_reel",outlet,PI*.5*s,48.)
		Details.hang(self,"shop_fuse",Vector3(inside+.109*s,1.29,-36.741),PI*.5*s,48.)
		# Washable splashback with a shared tool rail, over the sidewall
		# only. The trolley and the through lane remain unobstructed.
		box(Vector3(inside+.078*s,1.271,-45.),Vector3(.036,.951,5.16),white)
		box(Vector3(inside+.109*s,1.426,-45.),Vector3(.039,.119,4.49),dark)
		for j in 10:
			var hook=Vector3(inside+.141*s,1.413,-46.811+j*.403)
			box(hook,Vector3(.088,.035,.033),zinc)
			box(hook+Vector3(s*.034,.015,0.),Vector3(.025,.047,.033),zinc)
	# Drain beneath the compressor return along the rear wall; no lip
	# in the path of wheels or the crane's trolley.
	for x in [403.,410.,422.]:
		var rail=Vector3(x,.021,-55.59)
		box(rail,Vector3(5.216,.009,.217),dark)
		for i in 53:box(rail+Vector3((i-26)*.098,.008,0.),Vector3(.053,.009,.191),zinc)
		box(Vector3(x,4.775,-58.107),Vector3(5.097,.427,.159),dark)
		for k in 5:
			box(Vector3(x,4.625+k*.075,-58.012),Vector3(4.977,.039,.077),zinc)
		lamp(Vector3(x,4.39,-55.3),Color("c2d5da"),5.82,1.19,.47)

func update_weather():
	super.update_weather()
	if wired_glass:
		wired_glass.emission_energy_multiplier=.018+zone.shift.daylight*.82
	if minute_hand:
		var minute=zone.shift.minute
		minute_hand.rotation=Vector3(0.,PI,-TAU*fmod(minute,60.)/60.)
		hour_hand.rotation=Vector3(0.,PI,-TAU*fmod(minute,720.)/720.)
