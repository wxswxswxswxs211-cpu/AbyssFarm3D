extends RefCounted
# Three kinds of shared space. Keep the alleys clear for deliveries and
# reserve the same footprints for landscaping and pre-renovation saves.
const PADS=[
	Rect2(543.1,45.09,8.44,4.103),Rect2(557.96,42.869,3.66,1.375),
	Rect2(567.21,46.25,5.831,4.097),Rect2(569.147,55.29,3.437,1.47),
	Rect2(451.24,45.09,5.38,3.14),Rect2(456.164,61.55,3.578,8.071),
	Rect2(626.25,45.53,5.26,3.789),Rect2(634.65,46.045,5.381,3.664),
	Rect2(536.21,-65.821,7.054,6.184)]
const WALK=[Rect2(562.84,40.,2.31,14.),Rect2(552.,44.16,22.33,1.63),
	Rect2(560.72,54.1,1.82,16.39),Rect2(555.,63.,6.734,1.907),
	Rect2(573.33,16.,1.6,29.),Rect2(565.,43.903,14.02,1.557),
	Rect2(449.,47.111,2.,21.),Rect2(444.45,66.,16.52,1.713),
	Rect2(620.,43.61,36.,1.77),Rect2(631.62,43.,2.615,10.44),
	Rect2(534.02,-67.,2.272,14.14)]
const POSTS=[Vector2(556.43,43.279),Vector2(646.61,46.251),Vector2(460.337,55.418)]
const SHADE=[Vector2(552.217,47.397),Vector2(555.224,49.751),Vector2(559.253,47.836),
	Vector2(570.467,59.047),Vector2(566.371,62.481),Vector2(452.29,62.318),
	Vector2(621.98,49.319),Vector2(651.946,46.886),Vector2(537.371,-49.197)]

static func build(p):
	var z=p.zone
	var dark=z.surf("343d3a","steel")
	var sea=z.surf("4c7874","steel")
	var ox=z.surf("893f30","steel")
	var gold=z.surf("c49756","steel")
	var board=z.surf("996849","wood")
	var timber=z.surf("6b5a42","wood")
	var concrete=z.surf("98958b","concrete")
	# Washing line beside the back door. A crooked brace, a sagging wire,
	# and different household linens on the sheltered line.
	for x in [543.737,550.863]:
		p.box(Vector3(x,1.137,47.144),Vector3(.091,2.274,.091),sea,"metal")
		p.box(Vector3(x,2.268,47.144),Vector3(.089,.077,2.049),dark)
		p.strut(Vector3(x,1.757,47.144),Vector3(x,2.228,46.376),.068,sea)
	for j in 3:
		var d=46.261+.876*j
		for i in 12:
			var a=Vector3(543.737+i*.5938,2.267-.134*sin(i*PI/12.),d)
			var b=Vector3(543.737+(i+1)*.5938,2.267-.134*sin((i+1)*PI/12.),d)
			p.strut(a,b,.017,dark)
		if j==1:continue
		for i in 3:
			var at=Vector3(544.569+i*1.569+j*.723,2.157,d)
			var h=[.88,1.59,.736][i]
			var color=z.surf(["bdb09e","977867","7b8a82"][(i+j)%3],"cloth")
			for k in 10:
				var edge=at+Vector3((k-4.5)*.114,-h*.5,.036*sin(k*2.41))
				p.box(edge,Vector3(.126,h,.037),color,"",.271*cos(k*2.41))
				if k in [0,8]:p.box(edge+Vector3.UP*h*.5,Vector3(.036,.107,.073),timber)
	p.block(Vector3(547.279,1.064,47.134),Vector3(7.136,2.088,1.861),"wood")
	p.prop("busstop_bench",Vector3(559.826,.021,43.555),.898,0.)
	p.prop("busstop_bench",Vector3(570.948,.022,56.072),.914,PI+.067)
	# A shallow sandbox and an old climbing frame. The central passage and
	# both lines of sight across the yard remain clear at standing height.
	p.box(Vector3(568.793,.069,48.213),Vector3(2.424,.108,2.468),z.surf("b7a379","concrete"))
	for s in [-1.,1.]:
		p.box(Vector3(568.796+1.21*s,.174,48.211),Vector3(.136,.312,2.51),board,"wood")
		p.box(Vector3(568.796,.174,48.211+s*1.161),Vector3(2.28,.316,.131),sea,"wood")
		for end in [-1.,1.]:
			var x=571.813+s*.476
			p.box(Vector3(x,1.012,48.311+end*1.521),Vector3(.086,2.017,.088),ox)
		p.box(Vector3(571.813+s*.476,2.014,48.311),Vector3(.096,.092,3.101),sea)
	for end in [-1.,1.]:
		for k in 5:p.box(Vector3(571.813,.312+k*.306,48.311+end*1.521),Vector3(.997,.042,.061),gold)
	for k in 9:p.box(Vector3(571.813,2.015,46.919+k*.346),Vector3(.98,.053,.056),gold)
	p.block(Vector3(571.813,1.012,48.311),Vector3(1.036,2.034,3.088))
	# Garden allotment behind the bakery, pallet delivery behind the fish
	# counter, fenced refuse collection off the post office service lane.
	for x in [456.812,458.81]:
		p.box(Vector3(x,.186,65.368),Vector3(1.22,.337,7.266),timber,"wood")
		for s in [-1.,1.]:p.box(Vector3(x+s*.599,.249,65.34),Vector3(.069,.439,7.395),board)
		for i in 5:
			p.box(Vector3(x+.189,.649,62.22+i*1.42),Vector3(.052,1.279,.052),board)
			p.box(Vector3(x,.516,62.22+i*1.42),Vector3(1.281,.064,.048),timber)
	p.prop("wooden_fence_broken",Vector3(453.478,.014,45.971),1.199,.072)
	p.prop("Barrel",Vector3(455.326,.014,47.052),1.078)
	p.prop("Palet_stack",Vector3(627.699,.02,47.241),.734,.093)
	p.prop("Box_wood",Vector3(630.016,.02,47.447),.951,-.179)
	p.prop("metaltrashcan_beaten_filled",Vector3(636.192,.02,47.201),1.345,-.263)
	p.prop("Bags_1",Vector3(638.344,.02,48.433),.73,.026)
	p.box(Vector3(539.765,.857,-65.443),Vector3(6.832,1.727,.173),concrete,"stone")
	p.box(Vector3(542.994,.869,-62.907),Vector3(.176,1.743,5.141),concrete,"stone")
	p.prop("metaltrashcan_beaten_filled",Vector3(541.398,.018,-62.251),1.202,.644)
	p.prop("GarbageBag",Vector3(539.866,.024,-61.493),.81,-.12)
	for pt in POSTS:
		var foot=Vector3(pt.x,0.,pt.y)
		p.box(foot+Vector3.UP*1.889,Vector3(.129,3.778,.127),dark,"metal")
		p.box(foot+Vector3.UP*3.727,Vector3(.584,.17,.564),sea)
		p.box(foot+Vector3.UP*3.603,Vector3(.458,.086,.456),z.surf("dbb78c","",true))
		p.lamp(foot+Vector3.UP*3.3,Color("ffd29c"),8.,2.966)
