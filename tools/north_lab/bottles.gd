extends "res://larder_mesh.gd"
const CANTEENS=["pet","flask"]
const COLD=["soda","soda_pine","glass"]
func prepare_batch(z,base,keys,bake=true):
	dress(z,base)
	for key in keys:
		match key:
			"glass":river()
			"pet":spring()
			"flask":expedition()
			_:sparkling(key=="soda_pine")
		keep(z,key,bake)

func sparkling(herb):
	start(127.)
	var red="912e22" if not herb else "1a4638"
	# The shell, the two crimps and the recessed bottom share a wall.
	spin_wall([[4.7,.0],[4.7,15.,WELD],[3.4,22.1,ALU],[.51,23.76,"86887c"],[.0,24.17,ALU],
		[.0,25.,ROLLED],[.6,25.9,ALU],[2.41,26.7,WELD],[3.1,28.4,ALU],
		[6.,30.75,red,PAINT],[9.,32.46,red,PAINT],[11.,33.,red,PAINT],
		[111.,33.,WHITE,24 if herb else 23],[114.5,32.,red,PAINT],[117.4,30.,red,PAINT],
		[120.2,27.32,red,PAINT],[122.26,26.63,"bbb6a6"],[123.7,26.67,WELD],
		[124.,27.34,ALU],[124.82,27.68,ROLLED],[126.12,27.68,ALU],[126.7,27.34,ROLLED],
		[126.75,26.58,ROLLED],[126.13,26.36,"8e9084"],[123.06,25.44,WELD],
		[122.46,24.39,ALU],[123.82,23.54,ROLLED],[124.24,22.76,"cac6b7"],
		[124.24,.0,ALU]],32)
	oval_disc(Vector3(0.,124.42,11.),8.73,10.31,WELD,IRON)
	oval_disc(Vector3(0.,124.51,11.),8.16,9.61,"ccc7b8",IRON)
	spin_wall([[.0,2.2],[.61,2.36,WELD],[1.45,2.36,ALU],[1.76,1.68,ROLLED],[1.76,.0,ALU]],16,Y*124.22+Z*1.)
	close_piece("Body")
	begin()
	oval_disc(Vector3(0.,124.65,11.),8.1,9.6,"171915",NYLON)
	close_piece("Mouth")
	node.get_node("Mouth").hide()
	begin()
	# Pivot on the centre rivet. The hole stays open in profile.
	stamp=Transform3D(Basis(X,-PI*.5),-Y*.8)
	bezel(Y*11.7,Vector2(7.51,8.71),Vector2(4.88,5.3),.52,ROLLED,IRON,20)
	sheet([[-7.15,9.7],[-7.31,-1.12],[-5.22,-5.95],[.0,-7.03],[5.22,-5.95],[7.31,-1.12],[7.15,9.7],[4.39,5.95],[2.7,3.3],[-2.7,3.3],[-4.39,5.95]],-.35,.35,"d5cfc0",IRON,.18,ROLLED)
	for s in [-1.,1.]:
		screw(Vector3(s*4.25,.06,.39),Z,.92,WELD,.21,false)
	stamp=ID
	close_piece("Tab")
	node.get_node("Tab").position=Vector3(.0,.126,.001)

func river():
	start(267.)
	# Heavy bottle glass. The mouth is recessed down into the throat.
	const NECK="46613a"
	spin_wall([[6.,.0],[6.,18.,MALT,GLASS],[2.2,24.,NECK,GLASS],[.0,28.,MALT,GLASS],
		[.0,32.,"263f28",GLASS],[1.1,35.2,MALT,GLASS],[4.6,37.6,NECK,GLASS],
		[8.4,38.4,MALT,GLASS],[11.,38.55,"618455",GLASS],[12.,38.,MALT,GLASS],
		[28.,38.,MALT,GLASS],[29.,38.7,INK,PAINT],[119.,38.7,WHITE,25],[120.,38.,INK,PAINT],
		[142.,38.,MALT,GLASS],[152.,37.43,MALT,GLASS],[161.,35.41,MALT,GLASS],
		[168.,32.41,MALT,GLASS],[177.,26.,NECK,GLASS],[186.,19.72,MALT,GLASS],
		[196.,15.2,MALT,GLASS],[207.,13.6,MALT,GLASS],[221.,13.,MALT,GLASS],
		[222.,13.64,TEA,GOLD],[223.,13.63,TEA,GOLD],[226.,13.56,"183a40",PAINT],
		[227.,13.56,TEA,GOLD],[237.,13.36,"234949",PAINT],[238.,13.33,TEA,GOLD],
		[239.,12.67,MALT,GLASS],[248.,12.67,NECK,GLASS],[250.,14.77,"729161",GLASS],
		[252.,14.77,MALT,GLASS],[253.6,13.1,NECK,GLASS],[257.,13.1,MALT,GLASS],
		[259.,15.14,MALT,GLASS],[263.9,15.75,NECK,GLASS],[265.7,15.3,"83965e",GLASS],
		[266.8,14.9,"608246",GLASS],[267.,13.21,"99b880",GLASS],[266.54,11.46,"729064",GLASS],
		[264.58,10.8,MALT,GLASS],[237.,10.8,"213421",GLASS],[229.,8.64,"13231b",NYLON],
		[229.,.0,"0b1513",NYLON]],32)

func spring():
	start(267.)
	var c=SKYLIGHT
	var s="92b6bf"
	var cap="254559"
	# Ribbed PET with a petaloid foot and narrow neck seal.
	var rows=[[11.,.0],[11.,19.,s,PET],[6.,23.,c,PET],[2.5,28.,s,PET],[.0,32.,c,PET],
		[.0,34.,s,PET],[2.,38.,s,PET],[6.,41.,c,PET],[12.,42.,s,PET],[15.,42.,c,PET]]
	for k in 4:
		var y=16.+k*13.
		rows.append_array([[y,42.,c,PET],[y+2.3,39.74,"517782",PET],[y+4.,39.74,c,PET],
			[y+6.,42.,s,PET],[y+11.,42.,c,PET]])
	rows.append_array([[70.,41.,s,PET],[73.6,40.,c,PET],[74.,40.57,"ddd4bc",PAINT],
		[143.,40.57,WHITE,26],[143.5,40.,c,PET],[147.,42.,s,PET],[157.,42.,c,PET]])
	for k in 3:
		var y=158.+k*13.
		rows.append_array([[y,42.,c,PET],[y+1.8,39.76,"517782",PET],[y+3.,39.76,c,PET],[y+5.,42.,s,PET],[y+11.,42.,c,PET]])
	rows.append_array([[197.,41.31,c,PET],[203.,39.,s,PET],[211.,34.,s,PET],[218.,26.,c,PET],
		[224.,19.,s,PET],[229.,16.,c,PET],[233.,16.,s,PET],[234.,19.2,s,PET],[236.,19.2,c,PET],
		[237.,15.1,c,PET],[240.,15.1,s,PET],[240.4,17.7,cap,PAINT],[244.2,17.75,cap,PAINT],
		[245.,16.,INK,NYLON],[246.,18.,cap,PAINT],[264.,18.,cap,PAINT],[266.65,16.72,"4d7688",PAINT],
		[267.,15.2,cap,PAINT],[267.,.0,cap,PAINT]])
	pressed_foot=true
	spin_wall(rows,24)
	pressed_foot=false

func expedition():
	start(267.)
	skin(O,[[0,51,32,"697052",PAINT],[3,59,38,"858569",PAINT],[9,64,42,"586046",PAINT],
		[17,65,43,"626b51",PAINT],[22,65,43,"47452d",WEB],[27,66,44,"837345",WEB],
		[39,66,44,"857e52",WEB],[41,67,45,"ac8953",HIDE],[44,67,45,"57412e",HIDE],
		[59,67,45,"533c28",HIDE],[61,67,45,"9e7648",HIDE],[63,66,44,"493b26",HIDE],
		[157,66,44,"8c865d",WEB],[158,67,45,"412b1c",HIDE],[160,67,45,"936943",HIDE],
		[177,67,45,"52341e",HIDE],[179,67,45,"b38c61",HIDE],[181,66,44,"433e26",WEB],
		[192,65,43,"898057",WEB],[198,62,42,"625c3d",WEB],[201,59,39,"444334",WEB],
		[205,57,36,"737954",PAINT],[215,44,28,"717960",PAINT],[221,31,21,"6f7253",PAINT],
		[226,20,19,"717c5a",PAINT],[229,20,19,"8e896e",IRON]])
	spin_wall([[226.,.0],[226.,21.,WELD],[229.,23.,ALU],[230.,22.,WELD],[236.,22.,ALU],
		[237.,21.,WELD],[238.,24.,GRIP,NYLON],[242.,24.,INK,NYLON],[245.,23.,VOID,NYLON],
		[247.,24.,GRIP,NYLON],[263.,24.,"29322e",NYLON],[266.1,22.41,GRIP,NYLON],
		[267.,18.2,INK,NYLON],[265.,16.,VOID,NYLON],[265.,.0,GRIP,NYLON]],24)
	for d in [-1.,1.]:
		var s=d*Z
		for y in [51.,168.]:
			if d>0.:
				var o=s*45.4+Y*y
				round_box(o,Vector3(34.,23.,4.),2.61,BRASS,GOLD,.76)
				round_box(o+s*2.2,Vector3(28.,17.8,1.),1.8,"58381d",HIDE,.22)
				rivet(o+s*3.,s,3.27,"bc935c")
			else:
				for x in [-12.,12.]:
					rivet(s*44.4+X*x+Y*y,s,3.6,BRASS)
		for x in [-40.,40.]:
			var rot=Basis(Y,signf(x)*d*.41)
			stamp=Transform3D(rot,Vector3(x,108.,34.*d))
			round_box(O,Vector3(7.61,92.,3.24),1.46,"675936",WEB,.63)
		stamp=ID
	var ribbon=[Vector3(23.,247.,.0),Vector3(39.,245.,.0),Vector3(51.,233.,1.),Vector3(59.,215.,-2.),Vector3(59.,197.,0.),Vector3(52.,170.,0.)]
	for i in range(1,ribbon.size()):shaft(ribbon[i-1],ribbon[i],3.71,GRIP,NYLON,9)
