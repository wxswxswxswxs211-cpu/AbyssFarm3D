extends RefCounted
# Fitted in millimetres against the articulated, weighted fingers on both
# sizes. Each line stores the wrist offset to the contact axis, the three
# thumb azimuths and elevations, then four independent MCP/PIP/DIP curls.
# These are authored grip poses, not joint limits. Interpolate *before*
# solving the chains so that moving from the stock to the magazine opens
# the fingers continuously.
const SHAPES={
	"thin":[Vector3(33.6,6.,65.4),Vector3(80.5,29.4,-21.5),Vector3(11.4,-16.7,-21.6),Vector3(48.4,75.3,55.5),Vector3(77.7,60.9,36.9),Vector3(70.7,57.3,32.3),Vector3(56.,82.7,63.)],
	"rod":[Vector3(37.1,6.,66.9),Vector3(92.4,41.4,6.4),Vector3(28.3,8.9,-8.),Vector3(59.4,55.,37.6),Vector3(76.3,50.3,35.1),Vector3(68.2,46.,33.2),Vector3(48.8,85.5,65.8)],
	"light":[Vector3(41.5,6.,68.4),Vector3(99.,52.7,13.9),Vector3(24.2,7.,-7.9),Vector3(56.4,46.1,33.6),Vector3(70.3,42.9,31.2),Vector3(61.3,39.9,30.9),Vector3(38.1,48.4,40.8)],
	"handle":[Vector3(44.8,6.,72.5),Vector3(98.7,57.7,25.9),Vector3(23.8,7.4,-8.),Vector3(49.3,41.7,32.2),Vector3(59.8,41.3,31.4),Vector3(51.3,38.4,31.1),Vector3(34.7,40.1,35.4)],
	"cup":[Vector3(50.4,6.,68.8),Vector3(117.5,72.,16.9),Vector3(9.6,-2.,-8.4),Vector3(48.,41.7,32.4),Vector3(51.9,45.8,35.2),Vector3(46.,42.4,33.5),Vector3(39.9,37.3,28.4)],
	"cell":[Vector3(56.7,6.,70.1),Vector3(123.8,80.7,30.8),Vector3(15.5,5.2,-1.5),Vector3(44.1,36.9,29.6),Vector3(45.9,43.2,30.9),Vector3(41.1,39.8,28.9),Vector3(37.5,31.6,27.3)],
	"drink":[Vector3(64.3,6.,74.8),Vector3(125.,90.1,34.8),Vector3(14.7,7.7,-0.3),Vector3(36.,32.,28.6),Vector3(37.5,37.7,30.6),Vector3(33.7,34.4,28.1),Vector3(30.2,27.5,27.4)],
	"fruit":[Vector3(74.3,6.,78.6),Vector3(125.,95.2,61.1),Vector3(21.7,39.8,5.8),Vector3(30.8,26.4,26.),Vector3(31.8,31.5,27.4),Vector3(28.6,29.,25.6),Vector3(26.3,23.2,24.8)],
	"tin":[Vector3(85.1,6.,83.8),Vector3(125.,101.2,72.1),Vector3(31.8,40.,8.7),Vector3(26.6,20.4,22.1),Vector3(27.1,24.7,24.2),Vector3(24.3,23.3,23.3),Vector3(22.6,19.4,22.6)],
	"bottle":[Vector3(87.4,6.,71.1),Vector3(121.3,99.7,43.2),Vector3(17.8,7.3,-2.8),Vector3(43.9,33.4,25.4),Vector3(46.6,36.5,23.1),Vector3(41.5,34.9,24.5),Vector3(40.1,27.9,23.5)],
	"flat":[Vector3(26.5,6.,65.),Vector3(-15.1,17.4,-4.7),Vector3(36.1,16.4,-4.),Vector3(11.2,10.7,5.3),Vector3(9.3,10.8,4.2),Vector3(11.4,11.6,4.4),Vector3(20.,9.7,5.6)],
	"clip":[Vector3(40.6,6.,81.),Vector3(96.1,48.8,-1.8),Vector3(19.3,11.6,-7.6),Vector3(37.3,34.4,26.4),Vector3(42.,43.,30.3),Vector3(35.9,35.,28.7),Vector3(25.2,22.,19.2)],
	"mag":[Vector3(37.3,6.,77.4),Vector3(83.4,90.,36.7),Vector3(13.4,9.3,22.8),Vector3(25.,36.2,40.2),Vector3(28.3,48.4,38.8),Vector3(25.4,36.1,38.3),Vector3(8.5,25.2,32.6)],
	"gun":[Vector3(43.9,6.,70.2),Vector3(111.,57.8,19.5),Vector3(2.4,-1.6,-8.6),Vector3(46.5,45.6,33.2),Vector3(61.6,38.7,29.7),Vector3(50.2,39.,32.1),Vector3(36.9,37.3,31.9)],
	"small":[Vector3(41.6,6.,70.),Vector3(97.5,52.4,4.3),Vector3(14.3,6.7,-8.7),Vector3(54.4,47.4,27.2),Vector3(65.1,44.8,34.4),Vector3(52.9,44.2,37.),Vector3(38.5,47.,38.6)],
	"eagle":[Vector3(47.6,6.,69.3),Vector3(118.1,69.1,29.5),Vector3(-2.9,-1.5,-7.8),Vector3(51.8,38.7,26.2),Vector3(54.3,42.2,30.4),Vector3(48.5,39.8,29.4),Vector3(38.1,33.8,30.2)],
	"square":[Vector3(50.8,6.,67.6),Vector3(113.3,79.4,22.3),Vector3(-2.2,-2.1,-8.2),Vector3(55.1,40.7,26.7),Vector3(56.6,43.7,31.4),Vector3(51.7,41.3,30.3),Vector3(41.5,38.2,32.6)],
	"ak":[Vector3(48.5,6.,66.1),Vector3(108.8,71.8,21.9),Vector3(-2.9,-2.5,-7.7),Vector3(58.,44.2,28.7),Vector3(58.4,47.,37.2),Vector3(53.7,44.4,35.7),Vector3(44.8,44.3,37.7)],
	"bore":[Vector3(56.4,6.,67.8),Vector3(117.8,85.2,13.),Vector3(9.9,-2.4,-7.1),Vector3(50.1,41.,29.),Vector3(53.7,44.1,30.7),Vector3(47.6,41.7,30.3),Vector3(40.8,38.9,31.9)],
	"page":[Vector3(40.8,6.,61.4),Vector3(99,80.6,45.9),Vector3(29.2,10.4,-7.6),Vector3(65.4,55.2,32.8),Vector3(58.3,73.6,36.3),Vector3(82.5,101.8,37.2),Vector3(45.7,75,59.7)],
	"book":[Vector3(42.8,6.,62.),Vector3(97.8,53.6,8.2),Vector3(21.6,4.3,-11.3),Vector3(68.1,49.8,33.6),Vector3(72.,57.6,22.9),Vector3(86.5,101.8,21.6),Vector3(59.7,76.1,57.5)],
	"spine":[Vector3(45.,6.,63.9),Vector3(98.9,61.4,13.2),Vector3(21.5,3.9,-11.7),Vector3(64.2,49.2,31.4),Vector3(53.8,70.,49.9),Vector3(49.,98.2,60.8),Vector3(54.,80.1,59.3)],
	"sling":[Vector3(42.9,6.,71.3),Vector3(115.8,59.,5.6),Vector3(-0.8,-2.4,-7.2),Vector3(45.7,41.6,30.2),Vector3(54.2,43.9,32.1),Vector3(42.7,42.9,34.3),Vector3(31.5,34.9,33.4)],
	"bulky":[Vector3(53.1,6.,83.),Vector3(99.,81.3,30.2),Vector3(20.8,9.6,-6.6),Vector3(32.6,28.2,36.9),Vector3(36.,38.3,31.),Vector3(30.2,33.1,30.7),Vector3(25.2,15.9,12.2)],
	"lamp":[Vector3(40.1,6.,70.9),Vector3(97.9,47.7,0.8),Vector3(20.7,8.,-7.9),Vector3(46.8,49.3,44.4),Vector3(60.8,49.7,41.5),Vector3(57.8,40.2,33.),Vector3(36.2,45.2,39.9)],
	"slim":[Vector3(38.5,6.,73.9),Vector3(94.3,43.1,-7.9),Vector3(21.8,11.9,-7.9),Vector3(51.6,42.4,31.4),Vector3(63.8,45.1,33.3),Vector3(47.2,46.4,39.3),Vector3(33.1,38.8,32.5)],
	"block":[Vector3(54.3,6.,89.2),Vector3(99.,79.7,36.1),Vector3(19.4,10.3,-6.6),Vector3(14.9,28.4,37.8),Vector3(23.4,32.8,41.8),Vector3(16.4,25.9,41.4),Vector3(15.3,18.2,23.7)],
	"rail":[Vector3(62.,6.,82.6),Vector3(98.9,85.7,34.5),Vector3(18.8,10.5,-6.5),Vector3(33.1,28.2,36.9),Vector3(36.3,38.2,32.1),Vector3(30.4,33.5,31.8),Vector3(23.7,16.,18.9)],
	"lime":[Vector3(59.3,6.,83.),Vector3(99.,77.9,48.2),Vector3(32.8,12.7,-6.6),Vector3(31.5,29.8,29.6),Vector3(33.4,36.2,32.),Vector3(28.3,33.3,31.),Vector3(24.4,24.9,27.2)],
	"gear":[Vector3(59.8,6.,89.8),Vector3(99.,87.5,36.3),Vector3(22.6,9.4,-6.8),Vector3(16.2,23.8,31.8),Vector3(22.8,30.2,38.5),Vector3(16.4,23.1,37.2),Vector3(16.8,17.1,18.)],
	"largebox":[Vector3(78.,6.,92.),Vector3(99.,90.,56.),Vector3(11.1,11.9,-6.3),Vector3(14.5,13.1,16.8),Vector3(18.2,14.,26.2),Vector3(17.4,9.8,15.2),Vector3(12.4,19.8,23.3)],
	"case":[Vector3(69.1,6.,85.),Vector3(98.9,86.5,35.4),Vector3(18.9,10.5,-6.3),Vector3(30.1,19.9,41.),Vector3(29.6,36.9,39.),Vector3(26.3,28.1,33.3),Vector3(17.4,19.5,24.2)],
	"roundbox":[Vector3(56.5,6.,76.2),Vector3(97.2,83.4,32.3),Vector3(17.7,6.8,-7.9),Vector3(47.4,35.7,26.4),Vector3(49.8,39.6,31.5),Vector3(44.5,36.8,30.5),Vector3(29.1,32.2,32.9)],
	"pin":[Vector3(30.1,6.,68.7),Vector3(74.4,23.2,-27.7),Vector3(32.,4.4,-11.3),Vector3(79.8,53.2,31.9),Vector3(73.,69.6,49.2),Vector3(67.1,64.2,46.4),Vector3(50.2,86.7,64.5)],
	"blade":[Vector3(37.6,6.,68.3),Vector3(93.7,42.7,-4.3),Vector3(27.6,8.5,-7.6),Vector3(60.4,49.6,32.1),Vector3(67.4,55.4,40.6),Vector3(58.8,49.9,38.3),Vector3(39.2,48.1,39.3)],
}
const CYLINDERS=["thin","rod","light","handle","cup","cell","drink","fruit","tin"]
const RADII=[9.,13.,18.,22.,26.,32.,40.,50.,61.]

static func round_grip(radius):
	if radius<=RADII[0]:return SHAPES.thin
	for j in range(1,RADII.size()):
		if radius<=RADII[j]:
			var portion=inverse_lerp(RADII[j-1],RADII[j],radius)
			return tween(SHAPES[CYLINDERS[j-1]],SHAPES[CYLINDERS[j]],portion)
	return SHAPES.tin

static func tween(a,b,amount):
	if amount<=.0:return a
	if amount>=1.:return b
	var end=[]
	for k in 7:end.append(a[k].lerp(b[k],amount))
	if a.size()>=9 or b.size()>=9:
		var natural=Vector3(1.,-1.5,-2.)
		var tail=Vector3(-5.,0.,0.)
		end.append((a[7] if a.size()>=9 else natural).lerp(b[7] if b.size()>=9 else natural,amount))
		end.append((a[8] if a.size()>=9 else tail).lerp(b[8] if b.size()>=9 else tail,amount))
	return end

const Book=preload("res://arsenal_book.gd")

static func fore_height(id,action):
	if id in ["ns_famas","ns_famas_s","ns_ots14"]:return -.043
	if id in ["ns_aug","ns_aug3","ns_augshort"]:return -.023
	if id in ["ns_mp5","ns_mp5sd"]:return -.022
	if id in ["ns_m249","ns_pkm"]:return -.015
	if id in ["ns_scorpion","ns_rak"]:return -.004
	match action:
		"ar":return -.039
		"ak","smg":return -.022
		"field","bolt":return -.034
		"pump","single","twin","lever":return -.004
		"bow":return -.019
	return -.012

static func rake(id):
	if id=="sling1":return .566
	if id in Book.GUNS and Book.action(id) in ["bolt","single","twin","pump","lever","field"]:return .904
	return .249

static func trigger_hold(id):
	if id=="sling1":return Vector3(.001,.277,.051)
	if id in Book.GUNS and Book.action(id) in ["bolt","single","twin","pump","lever","field"]:
		return Vector3(0,.266,.011 if Book.action(id)=="bolt" else .03)
	return Vector3(0.,.288,.056)

static func shooting(id):
	if id in ["ns_gold","ns_silver","eagle"]:return SHAPES.eagle
	if id in ["ns_derr","ns_rose","ns_flare","ns_mkii"]:return SHAPES.small
	if id in ["sling1","sling2","double12"]:return SHAPES.sling
	if id in Book.GUNS and Book.hand(id):return SHAPES.gun
	return SHAPES.gun

static func support(id):
	if id=="sling1":return SHAPES.rail
	if id=="double12":return SHAPES.square
	if id=="sling2":return SHAPES.handle
	if id in ["ns_m249","ns_pkm"]:return SHAPES.block
	if id in Book.GUNS:
		match Book.action(id):
			"ak","pump":return SHAPES.cup
			"ar","smg","bull":return SHAPES.bore
			"bolt","field","twin","lever":return SHAPES.ak
			"single":return SHAPES.light
	return SHAPES.square
