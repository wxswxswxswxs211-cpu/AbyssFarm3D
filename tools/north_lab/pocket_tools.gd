extends "res://tool_surface.gd"
# The two pivot leaves are separate pieces within one indexed mesh.
# A spun reflector has a dark aperture and a raised phosphor, not a flat cap.
const LIST=["scissors","Flashlight"]
func prepare_batch(z,fallback,bake=true):
	mount(z,fallback)
	start(146.)
	scissors()
	finish(z,"scissors",bake)
	start(134.)
	lantern()
	finish(z,"Flashlight",bake)

func scissors():
	var y=60.3
	for s in [-1.,1.]:
		var z=Z*s
		var at=Vector3(s*18.,21.4,s*2.84)
		bezel(at,Vector2(17.21,21.4),Vector2(11.53,15.62),6.45,"6b3025",PAINT,24)
		bezel(at,Vector2(12.31,16.41),Vector2(11.,15.),5.62,"392922",TIRE,20)
		# Curved shanks into the forged shear blades. Opposite sides of
		# the cutting line are offset by the running clearance at the bolt.
		var tang=[[13.,34.],[18.41,39.],[7.72,53.64],[5.61,61.74],[-3.44,57.14],[-.62,52.1],[7.15,42.]]
		var middle=[[6.14,50.3],[5.61,58.],[3.1,85.],[-1.66,128.8],[-6.5,146.],[-7.36,139.6],
			[-6.93,111.4],[-6.14,76.34],[-6.32,60.4],[-4.72,55.81]]
		for xy in tang:xy[0]*=s
		for xy in middle:xy[0]*=s
		sheet(tang,s*2.82-3.24,s*2.82+3.24,"793827",DULL,1.41)
		sheet(middle,s*1.225-1.19,s*1.225+1.19,"a0a9ac",PLATE,.792)
		var band=[[4.41,66.4],[3.2,82.88],[-1.98,128.54],[-6.53,144.58],[-3.4,125.7],[.03,82.3],[1.3,67.11]]
		for xy in band:xy[0]*=s
		sheet(band,s*2.409-.19,s*2.409+.19,"d7d8d2",HONE,.114)
		roll(Y*y,z,[[1.53,.0],[1.53,5.81,OX],[2.61,5.86,BLADE],[3.24,5.61,BRIGHT],
			[3.45,4.1,OX],[4.21,3.94,"b48c53",GOLD],[4.52,3.1,BRASS,GOLD],[4.52,.0,ANCHOR,GOLD]],14)
		var prior=stamp
		stamp=Transform3D(Basis(Z,s*.62),Y*y)
		block(Vector3(.0,.0,s*4.58),Vector3(4.73,.93,.39),EBONY,OXIDE)
		stamp=prior

func lantern():
	const COAT="414744"
	const SEAL="232827"
	const PEWTER="7d827b"
	roll(O,Y,[[.0,.0],[.0,16.5,OX],[1.1,18.41,PEWTER],[1.62,18.39,STEEL],[2.16,19.47,COAT,DULL],
		[4.86,19.57,COAT,WEB],[5.7,19.1,PEWTER],[9.54,19.1,COAT,WEB],
		[10.41,18.51,STEEL],[10.41,17.13,COAT],[11.65,17.17,SEAL,TIRE],
		[12.25,18.76,POLISH],[13.3,19.27,COAT,DULL],[15.23,19.27,COAT],[15.7,17.93,STEEL],
		[18.47,17.68,COAT,PAINT],[18.47,17.9,OX],[19.31,17.9,NAVY],
		[19.32,17.65,OX],[66.19,17.68,"393c38",WEB],[67.19,17.97,COAT],
		[69.,18.34,PEWTER],[70.38,18.17,STEEL],[86.06,18.17,COAT,PAINT],
		[88.33,18.67,STEEL],[88.97,19.63,PEWTER],[90.31,19.63,"505551"],
		[90.78,20.31,OX],[92.36,20.29,NAVY,OXIDE],[94.76,20.1,SEAL,TIRE],
		[95.4,20.77,"b49154",GOLD],[96.65,20.77,ANCHOR,GOLD],[97.21,20.98,POLISH],
		[102.8,24.53,COAT,PAINT],[104.52,25.61,"5b5f55"],[106.12,25.6,COAT],
		[107.62,25.,STEEL],[109.2,25.,SEAL,TIRE],[109.3,25.87,OX],
		[112.4,26.5,COAT,DULL],[116.1,26.5,COAT,WEB],[117.51,25.54,PEWTER],
		[118.6,25.43,COAT],[119.,25.41,SEAL,OXIDE],[120.1,25.5,SEAL,TIRE],
		[121.,26.5,STEEL],[127.54,26.5,COAT,WEB],[128.3,26.38,OX],
		[132.73,25.2,COAT],[133.46,24.46,POLISH],[133.46,22.16,COAT],
		[132.79,21.85,OX],[132.41,21.61,BRIGHT],[131.7,21.42,SILVER],
		[131.7,20.38,STEEL],[130.46,20.28,SEAL,TIRE],[129.,19.7,NAVY],
		[128.88,18.9,SILVER],[128.54,18.3,"97b8b9",GLASS],[127.06,17.1,"969ca1",GLASS],
		[121.22,10.47,"c6d1d7",GLASS],[119.31,7.71,"969ca2",GLASS],[118.91,6.62,BLADE],
		[118.91,5.42,OX],[120.73,5.11,ANCHOR,GOLD],[122.6,4.7,BRASS,GOLD],
		[124.61,3.6,"ead4a1"],[125.1,3.0,CHALK],[125.5,.0,"efdca4"]],24)
	# Switch has its own guard, two scalloped ends and tactile ribs.
	round_box(Vector3(.0,77.7,-17.7),Vector3(14.3,19.34,4.66),3.9,SEAL,TIRE,1.22)
	round_box(Vector3(.0,78.9,-20.38),Vector3(10.39,12.66,2.77),2.5,"753529",PAINT,.93)
	for i in 4:
		var p=Vector3(.0,76.02+i*1.99,-21.74)
		block(p,Vector3(7.4,.73,.47),"9d5034",DULL)
	round_box(Vector3(.0,43.,-17.62),Vector3(18.25,22.36,1.64),2.1,"4d4e45",METAL,.31)
	round_box(Vector3(.0,43.,-18.53),Vector3(17.25,21.17,.45),1.63,OX,OXIDE,.176)
	punch(Vector3(.0,43.,-18.84),Y*19.5,-X*9.17,15,"cebc93")
	# Spring steel pocket clip returns against the back of the barrel.
	sheet([[-4.,12.31],[4.,12.32],[5.51,53.61],[5.,62.7],[2.25,64.14],[-2.25,64.14],[-5.,62.7],[-5.51,53.61]],18.12,20.24,STEEL,METAL,.526)
	round_box(Vector3(.0,41.32,20.31),Vector3(3.2,29.,.68),1.48,OX,OXIDE,.223)
	for y in [16.,59.]:
		shaft(Y*y+Z*16.52,Y*y+Z*20.48,2.84,POLISH,METAL,10)
