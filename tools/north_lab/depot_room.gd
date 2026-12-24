extends RefCounted

# Freight store 04. Coordinates follow the survey on the paper map. The
# loading door has jammed on its outer rail, leaving a two metre opening.
const CHART=preload("res://south_chart.gd")

static func indoor(p:Vector3):
	return p.y<3.23 and CHART.STORE.grow(-.07).has_point(Vector2(p.x,p.z))

static func build(line):
	var z=line.z
	var wall=z.surf("56635c","wood")
	var tin=z.surf("5d5145","steel")
	var cream=z.surf("ccc5ab","wood")
	var rust=z.surf("924933","steel")
	var slate=z.surf("3c4542","steel")
	var pitch=z.surf("262320","wood")
	# The north verge is on snow. A brick plinth fills the step to the slab.
	z.box(Vector3(-6.5,-.055,111.5),Vector3(7.16,.164,5.16),"847965","concrete")
	z.box(Vector3(-6.5,1.61,109.),Vector3(7.1,3.23,.18),"9d9989","plaster",true)
	for dir in [-1.,1.]:
		var side=-6.5+dir*3.5
		z.box(Vector3(side,.589,111.5),Vector3(.18,1.21,5.03),"805945","brick",true)
		z.box(Vector3(side,2.896,111.5),Vector3(.18,.694,5.03),"667066","wood",true)
		for dz in [-1,1]:
			z.box(Vector3(side,1.88,111.5+dz*1.825),Vector3(.18,1.4,1.35),"6e7366","wood",true)
		# Window glass with a real hit surface and welded steel bars.
		z.collide(z,Vector3(side,1.86,111.5),Vector3(.06,1.38,2.38)).set_meta("surface","metal")
		for y in [1.2,1.96,2.56]:
			line.piece(Vector3(side,y,111.5),Vector3(.235,.079,2.54),cream)
		for i in range(-4,5):
			var frame=i%4==0
			line.piece(Vector3(side+.06*dir,1.87,111.5+i*.294),Vector3(.132 if frame else .034,1.36,.083 if frame else .027),cream if frame else slate)
		line.piece(Vector3(side+.104*dir,1.17,111.5),Vector3(.405,.077,2.59),tin)
		line.piece(Vector3(side+.21*dir,1.224,111.5),Vector3(.212,.047,2.63),line.frost)
		for i in range(-2,3):
			line.piece(Vector3(side+dir*.104,2.92,111.5+i),Vector3(.035,.66,.056),pitch)
		var front=-6.5+dir*2.295
		z.box(Vector3(front,.482,114.),Vector3(2.49,.973,.19),"8a5c47","brick",true)
		z.box(Vector3(front,2.09,114.),Vector3(2.49,2.25,.19),"6e7566","wood",true)
		for i in 12:
			line.piece(Vector3(front-1.12+i*.204,2.09,114.104),Vector3(.044,2.203,.043),wall)
		for x in [side,-6.5+dir*1.09]:
			line.piece(Vector3(x,1.62,114.12),Vector3(.164,3.17,.157),pitch)
		# Shallow gable and purlins across the room.
		for end in [108.97,114.03]:
			for i in 14:
				var h=.84*(1.-i/14.)
				line.piece(Vector3(-6.5+dir*(.125+.25*i),3.173+h*.5,end),Vector3(.255,h,.196),wall)
			line.rod(Vector3(-6.5,3.966,end),Vector3(-6.5+dir*3.62,3.17,end),.147,tin)
		var roof=Vector3(-6.5+dir*1.925,3.65,111.5)
		var r=z.box(roof,Vector3(4.02,.157,6.04),"4c4a43","steel")
		r.rotation.z=-dir*.227
		z.collide(r,Vector3.ZERO,r.mesh.size).set_meta("surface","metal")
		z.box(roof+Vector3.UP*.116,Vector3(4.044,.11,6.065),"d0d4ca","snow").rotation.z=r.rotation.z
		for i in 7:
			var p=Vector3(-6.5+dir*3.821,3.181,108.68+i*.95)
			line.rod(p,Vector3(-6.5,4.078,p.z),.087,tin)
	z.box(Vector3(-6.5,2.86,114.),Vector3(2.132,.808,.202),"635649","wood",true)
	for dz in [109.23,111.5,113.75]:
		line.piece(Vector3(-6.5,3.163,dz),Vector3(7.1,.164,.142),pitch)
	line.piece(Vector3(-6.5,4.178,111.5),Vector3(.187,.121,6.14),line.frost)
	# Old side-sliding loading leaf, painted inventory numbers and power box.
	line.piece(Vector3(-6.53,2.513,114.228),Vector3(6.64,.102,.22),slate)
	line.piece(Vector3(-8.74,1.219,114.273),Vector3(2.31,2.411,.085),rust)
	for x in [-9.79,-9.02,-8.43,-7.68]:
		line.piece(Vector3(x,1.222,114.327),Vector3(.083,2.343,.052),tin)
	for y in [.113,1.07,2.31]:
		line.piece(Vector3(-8.74,y,114.337),Vector3(2.279,.096,.04),tin)
	line.lettering("04",Vector3(-8.73,1.75,114.37),.509,"eadcca",0.)
	line.piece(Vector3(-6.5,2.888,114.171),Vector3(2.614,.536,.083),cream)
	line.piece(Vector3(-6.5,2.888,114.184),Vector3(2.55,.476,.097),slate)
	line.lettering("С К Л А Д",Vector3(-6.5,2.895,114.242),.31,"ede2bc",0.)
	line.piece(Vector3(-4.72,1.493,114.203),Vector3(.56,.81,.194),tin)
	line.piece(Vector3(-4.72,1.49,114.313),Vector3(.494,.755,.063),slate)
	line.lettering("380 В",Vector3(-4.72,1.51,114.354),.126,"ffc579",0.)
	line.rod(Vector3(-4.72,1.54,114.218),Vector3(-4.72,3.06,114.218),.039,pitch)
	z.box(Vector3(-4.48,2.763,114.241),Vector3(.56,.155,.17),"ffdd9e","",false,z,true)
	z.light(Vector3(-4.48,2.63,114.585),1.12,4.,"ffca86")
	# The east wall faces the south road, not the station.
	line.piece(Vector3(-2.879,2.867,111.5),Vector3(.09,.592,3.416),rust)
	line.lettering("СКЛАД   04",Vector3(-2.82,2.865,111.5),.336,"f3e8c8",PI*.5)
	z.box(Vector3(-6.5,2.971,111.53),Vector3(1.325,.092,.28),"473e31","steel")
	z.box(Vector3(-6.5,2.902,111.53),Vector3(1.18,.06,.163),"ffe4b2","",false,z,true)
	z.light(Vector3(-6.5,2.595,111.315),2.57,5.22,"ffd7a1",true)
	z.put("desk1_weathered",-4.32,109.797,.814,.031,0.,true)
	z.put("desk_phone",-3.735,109.72,.171,.851,.2)
	z.put("paper_stack",-4.84,109.734,.024,.852,-.29)
	z.put("conference_chair",-3.831,110.99,.945,.024,-.83,true)
	z.put("wall_clock",-4.307,109.153,.513,2.118,.0)
	z.put("metaltrashcan_beaten_filled",-3.67,113.345,.682,.03,.21,true)
	for i in 3:
		z.put("Box_wood",-9.335+.917*(i%2),113.313-.968*floori(i/2.),.806,.029,.041*i,true)
	z.put("Bags_1",-9.313,113.256,.636,.851,.2)
