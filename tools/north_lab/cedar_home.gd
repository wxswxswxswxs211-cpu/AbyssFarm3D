extends "res://port_flat.gd"
# A single household, with a through hall instead of the common stair of
# Block 18. The threshold is the origin. Both pickups are real world items.
const BOOTS=Vector3(-4.13,.043,-4.77)
const BOTTLE=Vector3(4.08,.851,-5.01)

static func construct(g,unit)->Node3D:
	var home=new()
	# Reuse the window openings, radiators, frame, palette and operable leaf.
	var door=home.furnish(g.zone,unit)
	home.p.name="CedarHousehold"
	door.name="CedarHomeDoor"
	return door

func hall():
	# Open cased entries across the hall at -4 and -9. Both sides share
	# the same clear width so the route stays legible from the front door.
	for s in [-1.,1.]:
		var x=s*1.812
		for span in [[.246,2.202],[5.485,7.654],[10.359,12.565]]:
			var d=-(span[0]+span[1])*.5
			var length=span[1]-span[0]
			panel(x,1.817,d,.144,3.589,length,plaster,"stone")
			panel(x,.612,d,.181,1.168,length-.016,teal)
			panel(x,1.211,d,.211,.079,length-.019,room.fascia)
			panel(x,.118,d,.214,.162,length-.017,dark)
		for gate in [[-3.8435,3.283],[-9.0065,2.705]]:
			panel(x,3.097,gate[0],.144,1.031,gate[1],plaster,"stone")
			panel(x,2.581,gate[0],.209,.101,gate[1]+.153,timber)
			for end in [-1.,1.]:
				panel(x,1.282,gate[0]+end*gate[1]*.5,.212,2.5,.094,timber)
		for d in [-7.388,-12.467]:
			panel(5.026*s,1.816,d,6.283,3.585,.176,plaster,"stone")
			panel(5.026*s,.122,d,6.272,.175,.227,dark)
		for span in [[.356,7.285],[7.499,12.357],[12.574,16.631]]:
			panel(s*5.011,.032,-(span[0]+span[1])*.5,6.131,.02,span[1]-span[0],tile if s>0. and span[0]<12. else timber)
	# Wool runner with a faded stepped border and dark centre lozenges.
	panel(0.,.032,-7.054,1.493,.017,10.531,red)
	for s in [-1.,1.]:
		panel(.675*s,.046,-7.054,.039,.007,10.363,cloth)
		panel(.539*s,.047,-7.054,.061,.008,10.353,dark)
	for i in 15:
		var d=-2.238-i*.684
		p.box(Vector3(0,.047,d),Vector3(.369,.008,.369),dark,"",PI*.25)
		p.box(Vector3(0,.056,d),Vector3(.201,.007,.201),cream if i%2 else teal,"",PI*.25)
		for s in [-1.,1.]:panel(s*.429,.046,d,.058,.006,.163,cloth)
	# Shallow hook rack, appointment slips and a hanging scarf.
	panel(-1.693,1.854,-1.253,.078,.198,1.413,dark)
	for i in 4:panel(-1.592,1.852,-.743-.35*i,.134,.048,.044,room.iron)
	panel(-1.603,1.378,-1.443,.047,.992,.219,red)
	panel(-1.569,1.077,-1.444,.027,.07,.222,cream)
	for i in 3:
		var d=-6.017-.493*i
		panel(1.702,1.845,d,.056,.779,.441,dark)
		panel(1.663,1.845,d,.032,.643,.36,cloth if i!=1 else teal)
		for j in 3:panel(1.641,1.696+.147*j,d,.018,.025,.251,room.ink)
	for d in [-2.341,-9.829]:
		panel(0.,3.526,d,.218,.179,.221,dark)
		panel(0.,3.387,d,.413,.127,.416,room.glow)
		room.task_light(Vector3(0.,3.129,d))

func bedroom():
	pendant(-4.288,-4.241)
	# Two pillows against a low headboard. The runner stops short of the
	# boots so they rest on the floorboards without intersecting the weave.
	panel(-5.848,.318,-5.731,2.028,.551,2.638,dark,"wood")
	panel(-5.848,.712,-5.732,2.046,.231,2.545,cloth,"wood")
	panel(-5.848,.856,-5.397,2.067,.112,1.904,red)
	panel(-5.848,.706,-4.431,2.066,.397,.068,red)
	for s in [-1.,1.]:
		panel(-5.848+s*.489,.903,-6.644,.842,.175,.468,cloth)
		panel(-5.848+s*1.015,.73,-5.432,.078,.321,1.917,red)
	for d in [-4.692,-4.81,-6.124]:panel(-5.848,.924,d,2.008,.02,.059,cream)
	panel(-5.848,.651,-7.067,2.151,1.212,.128,timber,"wood")
	# Geometric wall hanging in wool, echoing the runner.
	panel(-5.854,2.227,-7.251,3.489,1.737,.067,red)
	for s in [-1.,1.]:
		panel(-5.854+1.611*s,2.227,-7.203,.059,1.704,.032,cloth)
		panel(-5.854,2.227+.771*s,-7.191,3.422,.052,.032,cream)
	for i in range(-3,4):
		for j in range(-1,2):
			var at=Vector3(-5.854+.424*i,2.227+.431*j,-7.197)
			p.bucket(dark).append(Transform3D(Basis(Vector3.FORWARD,PI*.25).scaled_local(Vector3(.274,.274,.023)),at))
			panel(at.x,at.y,-7.171,.115,.115,.022,cloth if (i+j)%2 else teal)
	# Bedside writing stool and a reading lamp left on.
	panel(-3.993,.668,-6.625,.837,.073,.721,timber,"wood")
	for x in [-4.311,-3.675]:
		panel(x,.339,-6.625,.065,.602,.563,dark,"wood")
	p.prop("circular_desklamp",Vector3(-3.898,.705,-6.773),.512,.324,false)
	p.prop("paper_stack",Vector3(-4.158,.705,-6.471),.039,-.227,false)
	p.lamp(Vector3(-3.868,1.108,-6.422),"ffbc73",3.874,1.627)
	p.prop("armchair_red",Vector3(-7.195,.043,-1.989),1.012,1.986)
	p.prop("books",Vector3(-6.012,.043,-1.98),.32,-.21,false)
	panel(-5.84,.051,-3.178,2.319,.016,1.796,teal)
	for i in 6:panel(-5.84,.068,-2.47-i*.286,2.148,.014,.041,cloth)

func kitchen():
	pendant(4.654,-5.064)
	# The cream enamel tabletop defines the item height, not the table legs.
	panel(4.633,BOTTLE.y-.043,-5.227,2.221,.086,1.057,cream,"wood")
	for s in [-1.,1.]:
		for v in [-1.,1.]:
			panel(4.633+s*.973,.404,-5.227+v*.421,.085,.724,.083,timber,"wood")
		panel(4.633+s*.974,.343,-5.227,.073,.068,.85,dark)
	panel(5.237,.859,-5.227,.584,.015,1.076,teal)
	panel(5.237,.722,-4.682,.584,.284,.022,teal)
	p.prop("mug",Vector3(5.142,.868,-5.062),.139,.684,false)
	p.prop("conference_chair",Vector3(6.328,.043,-5.246),.911,-1.647)
	p.prop("wall_clock",Vector3(3.145,2.248,-7.251),.508,0.,false)
	# Open sink stand with exposed trap, cracked splashback and drying rail.
	panel(5.511,1.412,-7.257,3.747,1.024,.071,tile)
	panel(5.508,.898,-6.82,3.816,.084,.867,room.trim,"metal")
	for x in [3.726,7.294]:
		for d in [-6.503,-7.133]:panel(x,.452,d,.071,.814,.073,room.iron,"metal")
	panel(5.091,.953,-6.833,1.195,.038,.592,room.iron)
	panel(5.091,.974,-6.833,.994,.011,.459,room.ink)
	panel(5.091,.758,-6.833,.914,.229,.496,room.slab,"metal")
	panel(5.091,.391,-6.833,.091,.608,.096,room.iron)
	panel(5.091,1.184,-7.174,.063,.467,.062,room.iron)
	panel(5.091,1.391,-7.03,.062,.062,.305,room.iron)
	panel(5.091,1.334,-6.911,.063,.091,.062,room.iron)
	panel(6.19,1.678,-7.091,1.639,.046,.047,dark)
	for k in 2:
		panel(5.716+k*.401,1.471,-7.075,.301,.467,.043,cloth if k else red)
		panel(5.716+k*.401,1.332,-7.046,.302,.055,.023,cream)
	for i in 5:p.tube(Vector3(6.668,.965+.033*i,-6.746),.189,.032,cloth if i%2 else room.trim)
	# Light at the scullery stays useful when the pantry doors are open.
	for s in [-1.,1.]:
		panel(4.884*s,3.452,-9.36,1.366,.136,.273,room.iron)
		panel(4.884*s,3.344,-9.36,1.27,.082,.202,room.glow)
		room.task_light(Vector3(4.884*s,3.126,-9.258))

func sitting_room():
	# A sofa against the partition faces the rear yard.
	panel(-5.195,.051,-14.887,4.088,.017,2.763,red)
	for s in [-1.,1.]:
		panel(-5.195+1.939*s,.065,-14.887,.047,.009,2.61,cloth)
		panel(-5.195,.072,-14.887+1.224*s,3.897,.009,.052,cloth)
	p.prop("couch_green",Vector3(-5.372,.043,-13.393),1.088,PI)
	panel(-5.012,.477,-15.043,1.572,.081,.714,timber,"wood")
	for x in [-5.566,-4.458]:panel(x,.242,-15.043,.082,.389,.592,dark,"wood")
	p.prop("paper_stack",Vector3(-5.272,.519,-15.079),.052,.18,false)
	p.prop("mug",Vector3(-4.476,.519,-14.936),.136,-.692,false)
	pendant(-4.759,-14.625)

func stairwell():
	# This household opens into a rear study rather than a shared stair.
	p.prop("desk1_weathered",Vector3(4.714,.043,-15.762),.849)
	p.prop("crt",Vector3(4.717,.892,-15.681),.617,-.104,false)
	p.prop("conference_chair",Vector3(4.636,.043,-14.349),.921,PI-.33)
	p.prop("desk_phone",Vector3(3.987,.893,-15.673),.145,.224,false)
	p.prop("books",Vector3(5.464,.893,-15.714),.267,-.279,false)
	panel(.0,2.248,-16.688,1.922,1.354,.085,dark)
	panel(.0,2.248,-16.633,1.746,1.179,.042,cream)
	panel(.0,2.248,-16.605,1.613,1.058,.021,teal)
	# Faded print of the surrounding hills and lake.
	for i in 21:
		var h=.31+.142*sin(i*.476)+.048*cos(i*1.78)
		panel(-.759+.0759*i,2.044+h*.5,-16.587,.0759,h,.017,room.fascia)
	for k in 4:
		panel(.112*sin(k),1.993-.064*k,-16.585,.682-.123*k,.022,.023,cloth)
	p.lamp(Vector3(3.793,2.414,-14.61),"e7c998",5.31,1.779)
