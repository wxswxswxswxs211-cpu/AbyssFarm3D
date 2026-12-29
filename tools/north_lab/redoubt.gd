extends "res://outfit_mesh.gd"
const MATERIALS=["MedKit_Gdt","PillBottle_Gdt","gauze","chart","dispatch_11"]
func prepare_batch(z,base,bake=true):
	setup(z,base)
	for key in MATERIALS:
		unwrap_scale=Vector3.ONE
		match key:
			"MedKit_Gdt":locker()
			"PillBottle_Gdt":tablets()
			"gauze":linen()
			"chart":map_sheet()
			"dispatch_11":cooler()
		lay(z,key,bake)

func locker():
	start(454.,Y*74.-Z*11.)
	var color="435949"
	var deep="2b3834"
	# Pressed steel lid and matching rolled halves with recessed gasket.
	horizontal(Vector3(0.,46.,-1.),Vector3(441.,92.,352.),22.,color,PAINT,9.,3)
	horizontal(Vector3(0.,85.6,-1.),Vector3(449.,8.3,361.),24.,deep,PAINT,.0,3)
	horizontal(Vector3(0.,91.,-1.),Vector3(443.,5.4,354.),21.,"182320",NYLON,.0,2)
	horizontal(Vector3(0.,96.5,-1.),Vector3(450.,9.,361.),24.,"526453",PAINT,2.41,3)
	horizontal(Vector3(0.,119.3,-1.),Vector3(446.,47.,357.),24.,color,PAINT,9.,3)
	for side in [-1.,1.]:
		for x in [134.,176.]:
			horizontal(Vector3(x*side,143.,-1.),Vector3(24.,9.2,283.),10.,"546353",PAINT,3.65,2)
		for z0 in [-89.,89.]:
			round_box(Vector3(220.*side,46.,z0),Vector3(4.,28.,75.),1.18,"31443d",PAINT,.0,1)
		var x0=side*151.
		# Two pivot ears and spring catches. There is air under the bail.
		round_box(Vector3(x0,57.,-179.),Vector3(52.,45.,5.2),5.11,"858779",METAL,.51,1)
		round_box(Vector3(x0,115.,-181.),Vector3(44.,25.,7.7),4.97,PLATED,METAL,.0,1)
		for dx in [-16.,16.]:rivet(Vector3(x0+dx,43.,-182.),-Z,2.77,SILVER)
		roll(Vector3(x0,113.,-186.),X,[[-21.,.0],[-21.,5.,WELD],[21.,5.,PLATED],[21.,.0,SILVER]],10)
		roll(Vector3(x0,80.,-189.),X,[[-26.,.0],[-26.,6.8,WELD],[26.,6.8,PLATED],[26.,.0,SILVER]],12)
		round_box(Vector3(x0,85.,-191.),Vector3(32.,53.,7.41),4.6,SILVER,METAL,1.47,2)
		round_box(Vector3(x0,86.,-194.8),Vector3(22.,24.,1.82),2.3,"777b6d",METAL,.0,1)
		tubular([Vector3(x0-19.,81.,-190.),Vector3(x0-19.,109.,-189.),
			Vector3(x0-15.,116.,-190.),Vector3(x0+15.,116.,-190.),
			Vector3(x0+19.,109.,-189.),Vector3(x0+19.,81.,-190.)],2.03,PLATED,METAL,6)
		round_box(Vector3(x0,90.,178.),Vector3(61.,61.,6.),4.5,deep,PAINT,.0,1)
		roll(Vector3(x0,91.,182.),X,[[-34.,.0],[-34.,6.3,WELD],[33.,6.3,color,PAINT],[33.,.0,PLATED]],9)
		round_box(Vector3(66.*side,51.,-181.),Vector3(28.,32.,9.),4.9,deep,PAINT,.81,1)
		rivet(Vector3(66.*side,51.,-186.),-Z,6.,PLATED)
	tubular([Vector3(-66.,51.,-182.),Vector3(-66.,45.,-202.),Vector3(-62.,42.,-208.),
		Vector3(-55.,42.,-210.),Vector3(55.,42.,-210.),Vector3(62.,42.,-208.),
		Vector3(66.,45.,-202.),Vector3(66.,51.,-182.)],4.,PLATED,METAL)
	roll(Vector3(.0,42.,-210.),X,[[-49.,.0],[-49.,7.,EBONY,NYLON],[-46.,10.1,"3d3831",NYLON],
		[46.,10.1,"312f29",NYLON],[49.,7.,EBONY,NYLON],[49.,.0,EBONY,NYLON]],12)
	horizontal(Vector3(.0,143.4,.0),Vector3(192.,1.83,144.),3.72,MILK,LABEL,.0,2)
	round_box(Vector3(.0,118.,-180.),Vector3(93.,34.,1.98),2.4,NAVY,LEAD,.0,2)

func tablets():
	start(115.)
	var amber="83451d"
	var rim="552810"
	var white="dfd6bb"
	spin_wall([[4.4,.0],[4.4,21.,rim,AMBER],[3.,22.61,amber,AMBER],[.42,27.4,rim,AMBER],
		[.0,32.,amber,AMBER],[1.54,35.,amber,AMBER],[5.,36.6,rim,AMBER],
		[6.74,36.6,amber,AMBER],[8.,36.,amber,AMBER],[11.,36.,amber,AMBER],
		[11.47,36.52,white,LABEL],[73.47,36.52,white,LABEL],[74.,36.,amber,AMBER],
		[76.,36.,rim,AMBER],[80.5,35.63,amber,AMBER],[84.3,34.36,amber,AMBER],
		[88.75,30.,amber,AMBER],[91.,27.8,rim,AMBER],[92.,27.4,amber,AMBER],
		[92.46,30.1,amber,AMBER],[94.,30.3,amber,AMBER],[95.,29.,rim,AMBER],
		[95.02,32.8,"a39a83",NYLON],[95.8,33.3,white,NYLON],[98.,33.3,white,NYLON],
		[98.09,32.6,"817e6d",NYLON],[98.9,32.6,"807562",NYLON],[99.12,33.8,white,NYLON],
		[111.92,33.8,white,NYLON],[114.35,32.57,white,NYLON],[115.,30.7,"f1e9d4",NYLON],
		[115.,28.4,white,NYLON],[114.4,26.3,"b9ab92",NYLON],[114.3,.0,white,NYLON]],32)
	for j in 30:
		stamp=Transform3D(Basis(Y,TAU*j/30.),O)
		round_box(Vector3(.0,105.66,33.94),Vector3(2.27,11.7,1.374),.65,"ded5b9",NYLON,.0,1)
	stamp=ID

func linen():
	start(151.,Y*21.)
	var ivory="e4e0c9"
	var umber="a68a65"
	horizontal(Y*3.2,Vector3(136.8,6.4,91.),4.3,"beba97",HEM,1.78,3)
	for j in 3:
		var path=X*(j-1)*42.7+Y*23.15
		var rows=[[-40.,5.4],[-40.7,6.8,umber,GRAIN],[-41.,8.25,"e1c18c",GRAIN],
			[-41.68,9.3,ivory,ROLL],[-41.9,14.,ivory,ROLL],[-41.67,15.8,ivory,ROLL],
			[-40.13,16.65,ivory,ROLL],[-12.72,16.83,ivory,ROLL],[14.71,16.83,ivory,ROLL],
			[40.23,16.41,ivory,ROLL],[41.5,15.5,ivory,ROLL],[41.82,10.3,ivory,ROLL],
			[41.,9.5,"d9ccb2",ROLL],[40.81,7.3,"c1a177",GRAIN],
			[40.,5.4,"86684b",GRAIN],[-40.,5.4,"745735",GRAIN]]
		roll(path,Z,rows,20)
	# A taut printed paper band holds the rolls and tray together.
	var contour=[[-51.,4.8],[-57.7,5.4],[-61.9,12.1],[-62.78,21.8],[-61.3,30.11],[-58.16,35.1],
		[-54.71,38.4],[-50.21,40.45],[-43.25,41.52],[-24.,41.18],[.0,41.64],[24.,41.18],
		[43.25,41.52],[50.21,40.45],[54.71,38.4],[58.16,35.1],[61.3,30.11],[62.78,21.8],[61.9,12.1],[57.7,5.4],[51.,4.8]]
	var last=[]
	for j in contour.size():
		var pair=contour[j]
		var v=Vector3(pair[0],pair[1],.0)
		var inner=v+(Y*21.31-v).normalized()*1.37
		var side=-Z*21.72
		var row=[v+side,v-side,inner-side,inner+side]
		if j>0:
			var dir=(row[0]-last[0]).cross(Z).normalized()
			dir=-dir
			quad(last[0],last[1],row[1],row[0],dir,ivory,BAND)
			quad(last[2],last[3],row[3],row[2],-dir,"c2b99b",HEM)
			quad(last[0],row[0],row[3],last[3],-Z,"ac9771",GRAIN)
			quad(last[1],row[1],row[2],last[2],Z,"ac9771",GRAIN)
		if j==0 or j==contour.size()-1:
			quad(row[0],row[1],row[2],row[3],-Y,"ad9d84",HEM)
		last=row

# A single sheet with softened valley and ridge folds, warp at both
# corners and a pale return edge. The grid stays registered to the real
# paper map used by the M view. Bottom stock is three thinner leaves.
func map_sheet():
	start(367.,Y*16.)
	for k in 3:
		var w=338.-k*2.21
		horizontal(Vector3(1.4*k,1.25+k*2.71,-2.*k),Vector3(w,2.52,223.2-k*2.53),2.33,
			["806647","b39c7a","cdbe97"][k],HEM,.56,2,.006*k)
	var points=[.0,.018,.10,.221,.24,.25,.26,.284,.437,.485,.5,.515,.532,.685,.73,.75,.77,.803,.913,.988,1.]
	var spans=[.0,.046,.284,.475,.5,.528,.714,.932,1.]
	var prev=[]
	var delta=Y*1.144
	for j in spans.size():
		var row=[]
		var v=spans[j]
		for i in points.size():
			var u=points[i]
			var fold=absf(fmod((u+.25)*2.,1.)-.5)*2.
			fold=1.-fold
			var high=10.12+fold*12.61+absf(v-.5)*15.92
			high+=sin(19.1*u+v*.58)*(.84+1.81*absf(v-.5))+sin(v*18.)*.54
			var p=Vector3(179.5-u*359.,high,125.-v*250.)
			row.append(p)
			if j==0 or i==0:continue
			var a=prev[i-1]
			var b=prev[i]
			var d=row[i-1]
			quad(a,b,p,d,Y,WHITE,ATLAS)
			quad(a-delta,b-delta,p-delta,d-delta,-Y,"e6d4b3",HEM)
			if j==1:quad(a,b,b-delta,a-delta,Z,"bba882",HEM)
			if j==spans.size()-1:quad(p,d,d-delta,p-delta,-Z,"c0a87d",HEM)
			if i==1:quad(a,d,d-delta,a-delta,X,"a38e65",HEM)
			if i==points.size()-1:quad(b,p,p-delta,b-delta,-X,"bea786",HEM)
		prev=row

# Station 11. A breakaway red inspection seal identifies the unconsumable
# consignment on the receiving bench, in hand and in the luggage bay.
func cooler():
	start(458.,Y*149.+Z*7.75)
	var fibre="c4bfa6"
	var teal="335953"
	var trim="25413f"
	var grey="62665e"
	var web="384440"
	var lacquer="813326"
	horizontal(Y*101.,Vector3(435.,179.,285.),24.,fibre,PAINT,6.8,3)
	horizontal(Y*18.,Vector3(442.,25.,294.),26.,web,NYLON,5.,3)
	horizontal(Y*32.,Vector3(436.,4.,287.),24.,grey,PAINT,1.12,2)
	horizontal(Y*184.,Vector3(445.,10.,295.),27.,trim,PAINT,2.1,3)
	horizontal(Y*192.,Vector3(442.,6.,290.),25.,"192526",NYLON,.0,3)
	horizontal(Y*217.,Vector3(450.,44.,303.),26.,teal,PAINT,6.4,3)
	horizontal(Y*198.,Vector3(450.,6.,301.),26.,"517169",PAINT,1.4,2)
	for s in [-1.,1.]:
		var x=164.*s
		# Two webbing belts wrap around a hard composite insert.
		for k in [-1.,1.]:
			round_box(Vector3(x,108.,k*144.),Vector3(43.,156.,6.),3.,web,HEM,.82,1)
			round_box(Vector3(x,107.,k*147.1),Vector3(27.,153.,2.),1.,trim,HEM,.0,1)
			round_box(Vector3(218.*s,104.,k*84.),Vector3(3.,109.,26.),1.,fibre,PAINT,.0,1)
		round_box(Vector3(x,149.,150.),Vector3(44.,53.,5.),4.,grey,METAL,.61,1)
		round_box(Vector3(x,213.,152.),Vector3(42.,27.,6.),3.,PLATED,METAL,.0,1)
		round_box(Vector3(x,180.,156.4),Vector3(32.,61.,6.),4.,SILVER,METAL,1.15,2)
		round_box(Vector3(x,170.,159.6),Vector3(22.,22.,1.3),2.3,grey,METAL,.0,1)
		roll(Vector3(x,205.,158.7),X,[[-20.,.0],[-20.,5.6,grey],[20.,5.6,PLATED],[20.,.0,SILVER]],10)
		for k in [-1.,1.]:rivet(Vector3(x+12.*k,130.,153.),Z,3.1,PLATED)
		roll(Vector3(x,192.,-145.),X,[[-31.,.0],[-31.,6.5,grey],[31.,6.5,trim,PAINT],[31.,.0,PLATED]],10)
		horizontal(Vector3(x,241.,.0),Vector3(42.,7.,269.),7.,trim,NYLON,3.,2)
		for h in [-1.,1.]:
			horizontal(Vector3(104.*s,240.,h*72.),Vector3(19.,9.,102.),8.,teal,PAINT,2.,2)
		var base=Vector3(73.*s,244.,.0)
		round_box(base,Vector3(33.,14.,42.),6.4,grey,METAL,1.9,2)
		roll(base+Y*5.7,Z,[[-22.,.0],[-22.,7.,WELD],[22.,7.,PLATED],[22.,.0,SILVER]],9)
	tubular([Vector3(-73.,250.,.0),Vector3(-73.,273.,.0),Vector3(-66.,281.,.0),
		Vector3(66.,281.,.0),Vector3(73.,273.,.0),Vector3(73.,250.,.0)],6.4,PLATED,METAL,9)
	roll(Vector3(.0,281.,.0),X,[[-57.,.0],[-57.,9.,trim,NYLON],[-52.,12.,web,NYLON],
		[52.,12.,web,NYLON],[57.,9.,trim,NYLON],[57.,.0,trim,NYLON]],12)
	for s in [-1.,1.]:
		round_box(Vector3(.0,103.,143.1*s),Vector3(148.,111.,2.8),5.,MILK,LABEL,.0,2)
		for x in [-67.,67.]:
			for h in [-48.,48.]:rivet(Vector3(x,103.+h,145.*s),Z*s,2.18,grey)
	round_box(Vector3(.0,216.,152.),Vector3(93.,34.,2.),3.,NAVY,LEAD,.0,2)
	# The seal lies over the latch, with space for the eyelet and tag.
	round_box(Vector3(164.,151.,163.),Vector3(18.,48.,6.),2.,lacquer,PAINT,.91,1)
	rivet(Vector3(164.,164.,166.),Z,2.26,DUST)
	rivet(Vector3(164.,139.,166.),Z,4.7,DUST)
