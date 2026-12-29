extends RefCounted
# The shore and the lighthouse printed on a local postcard reappear on
# the cafe sign. Small fittings share the existing material batches.
var r
var p
var terracotta
var sea
var haze
var navy
var copper
var coal
var faded

func setup(room):
	r=room
	p=r.p
	terracotta=r.z.coating("b35538","oil")
	sea=r.z.coating("427672","oil")
	haze=r.z.coating("b7c8b7","linen")
	navy=r.z.coating("30444d")
	copper=r.z.coating("98553b")
	coal=r.z.coating("303431")
	faded=r.z.coating("887566","aggregate")

# A flat panel in wall space, not a depth-biased decal.
func tile(frame,x,y,d,w,h,l,col):
	p.box(frame*Vector3(x,y,d),Vector3(w,h,l),col,"",frame.basis.get_euler().y)

func wall_art(at,angle,w,h,theme):
	var f=Transform3D(Basis(Vector3.UP,angle),at)
	tile(f,0.,0.,0.,w+.132,h+.132,.071,r.cedar)
	tile(f,0.,0.,.037,w+.088,h+.088,.022,r.paper)
	tile(f,0.,0.,.049,w,h,.015,haze if theme!=2 else navy)
	# Block-printed sun, low islands, two skylines and a breakwater.
	var side=1. if theme==0 else -1.
	var centre=Vector3(-w*.206*side,h*.18,.067)
	p.tube(f*centre,h*.171,.014,r.brass if theme==2 else terracotta,false,f.basis.z)
	for k in 18:
		var x=w*(k+.5)/18.-w*.5
		var ridge=h*(.072+.212*absf(cos(k*.213+theme*.83))+.066*sin(k*.729))
		tile(f,x,-h*.209+ridge*.5,.079,w/18.+.001,ridge,.019,sea)
	tile(f,0.,-h*.306,.095,w,h*.385,.021,navy if theme!=2 else r.tea)
	for k in 5:
		var x=(.256-.04*k)*w*side
		tile(f,x,-h*(.22+k*.051),.111,w*(.398-.052*k),h*.033,.019,sea if k!=3 else r.brass)
	if theme==0:
		var x=w*.185
		tile(f,x,h*.03,.12,h*.123,h*.394,.025,r.linen)
		tile(f,x,h*.091,.137,h*.128,h*.069,.023,terracotta)
		tile(f,x,h*.257,.14,h*.197,h*.069,.027,r.cedar)
		tile(f,x,h*.325,.132,h*.119,h*.075,.027,r.brass)
		tile(f,x,h*.383,.133,h*.167,h*.061,.032,terracotta)
	else:
		var x=-w*.14
		tile(f,x,-h*.121,.129,w*.426,h*.129,.019,terracotta)
		tile(f,x-w*.068,-h*.015,.133,w*.175,h*.091,.024,r.linen)
		tile(f,x-w*.093,h*.062,.146,w*.042,h*.097,.021,r.cedar)
		tile(f,x+w*.074,h*.063,.14,w*.016,h*.32,.023,r.linen)
		p.strut(f*Vector3(x+.086*w,h*.206,.148),f*Vector3(x+.206*w,-h*.071,.148),.018,r.linen)

func house(room):
	setup(room)
	# Café tables and a folding till. The window faces the pier; the two
	# printed cards face one another above the booth and by the entrance.
	wall_art(Vector3(-8.127,1.94,-2.792),PI*.5,1.777,1.233,0)
	wall_art(Vector3(-1.42,1.897,-1.777),-PI*.5,1.091,.769,1)
	r.box(-6.718,1.051,-5.169,.535,.175,.402,r.iron)
	r.box(-6.718,1.193,-4.998,.481,.273,.134,r.tea)
	r.box(-6.718,1.219,-4.921,.377,.13,.046,coal)
	for x in [-6.771,-6.716,-6.661,-6.606]:
		r.box(x,1.221,-4.894,.034,.056,.016,haze)
	p.sign_text("КАССА",Vector3(-6.719,.531,-4.641),.114)
	# Warm timber rails and a tiled splashback break up the working wall.
	for x in [-7.999,-1.532]:
		var s=-1. if x> -4. else 1.
		r.box(x-s*.102,.682,-3.882,.04,1.112,6.985,sea)
		r.box(x-s*.068,1.256,-3.882,.081,.095,7.011,r.board)
		for j in 12:r.box(x-s*.073,.704,-.637-j*.567,.045,1.021,.033,r.tea)
	service_counter()
	# Family room and studio reflect different occupants.
	wall_art(Vector3(8.124,1.868,-3.884),-PI*.5,1.836,1.258,1)
	wall_art(Vector3(-8.121,2.173,-11.818),PI*.5,1.66,.933,2)
	wall_art(Vector3(-8.123,1.707,-15.053),PI*.5,.883,.725,0)
	wall_art(Vector3(1.445,1.872,-14.864),PI*.5,.845,1.033,1)
	# Luggage on the family cabinet. A shelf above the desk holds
	# repair manuals, against the interior wall rather than across the window.
	r.box(-7.949,1.324,-11.799,.386,.055,1.904,r.board)
	p.prop("books",Vector3(-7.909,1.357,-11.799),.288,PI*.5,false)
	for j in [-1.,1.]:
		r.box(-8.088,1.21,-11.799+j*.744,.079,.228,.067,r.iron)
		p.strut(Vector3(-8.09,1.115,-11.799+j*.744),Vector3(-7.802,1.302,-11.799+j*.744),.046,r.iron)
	p.prop("Bags_1",Vector3(7.551,1.902,-13.61),.379,PI*.5,false)
	r.box(1.414,1.691,-3.558,.115,.153,1.307,r.board)
	for j in 4:
		r.box(1.501,1.681,-4.039+.311*j,.143,.035,.045,copper)
		r.box(1.563,1.722,-4.039+.311*j,.03,.073,.041,r.brass)
	for j in 3:
		r.box(1.51+.012*j,1.29,-3.778+.075*j,.076,.74,.095,[terracotta,copper,r.cloth][j])
	r.box(1.608,.987,-3.701,.178,.052,.229,r.cloth)
	# Worn brass light switches at hand height, a telephone by the sofa.
	for at in [Vector3(1.417,1.301,-6.832),Vector3(-1.417,1.31,-9.004),Vector3(4.421,1.301,-9.311)]:
		var s=signf(at.x) if at.x<4. else -1.
		r.box(at.x,at.y,at.z,.051,.178,.143,r.linen)
		r.box(at.x+s*.031,at.y,at.z,.033,.105,.081,r.iron)
	p.prop("desk_phone",Vector3(5.259,.458,-4.017),.083,-1.08,false)
	alley()
	yard()

func alley():
	# Shallow service panels and heating mains on the two blank end walls.
	# The lane is kept clear at shoulder height for both the wagon and walkers.
	for d in [-2.97,-10.741,-16.478]:
		r.box(8.563,1.675,d,.128,3.378,.134,r.iron)
		for y in [.639,1.893,2.987]:r.box(8.565,y,d,.171,.091,.213,copper)
	for z in [-4.763,-9.104,-13.632]:
		r.box(8.529,.337,z,.073,.597,4.209,faded)
		r.box(8.585,.66,z,.109,.088,4.196,r.iron)
	for y in [2.705,2.939]:
		r.box(8.72,y,-9.449,.14,.145,13.866,r.iron if y>2.8 else copper)
		for j in 5:r.box(8.637,y-.093,-3.16-3.154*j,.331,.047,.075,coal)
	r.box(8.536,1.67,-2.119,.078,1.611,1.164,r.tea)
	r.box(8.59,1.688,-2.119,.064,1.449,1.031,navy)
	p.sign_text("14A",Vector3(8.636,1.93,-2.116),.41,"e8d5a2",PI*.5)
	p.sign_text("01    02",Vector3(8.635,1.487,-2.116),.173,"e0ce9e",PI*.5)
	r.box(8.637,1.231,-2.139,.025,.047,.601,r.brass)
	p.strut(Vector3(8.641,1.365,-2.179),Vector3(8.641,1.232,-2.437),.042,r.brass)
	p.strut(Vector3(8.641,1.094,-2.179),Vector3(8.641,1.232,-2.437),.042,r.brass)
	# Back passage canopy light, communal parcel cubbies and service meters.
	r.box(0.,2.977,-17.277,1.238,.16,.319,coal)
	r.box(0.,2.909,-17.373,1.108,.087,.176,r.lamp)
	p.lamp(Vector3(0.,2.727,-17.773),"f6d1a7",4.56,1.84)
	for j in 2:
		var x=-2.274+.44*j
		r.box(x,1.635,-17.083,.394,.667,.185,r.iron)
		r.box(x,1.635,-17.196,.342,.62,.064,sea)
		r.box(x,1.765,-17.249,.206,.112,.065,coal)
		r.box(x,1.415,-17.239,.212,.049,.037,r.linen)
		r.box(x,2.629,-17.069,.044,1.323,.038,coal)
	for j in range(8):
		var d=-1.892-.384*j
		r.box(1.086,1.532,d,.112,1.103,.376,navy)
		r.box(1.009,1.535,d,.046,1.041,.335,sea)
		var h=1.886+.048*sin(j*.86)
		r.box(.987,h,d,.034,.054,.163,r.paper if j!=3 else r.brass)
	# Distinctive flat number beside the rear entrance.
	r.box(2.119,2.164,-17.061,1.108,.704,.087,r.tea)
	p.sign_text("14A",Vector3(2.119,2.16,-17.12),.418,"ead7b1",PI)

func shop(room):
	setup(room)
	# Numbered storage shelves behind the counter. Access to the stock
	# room stays visible from the doorway, including under the end sign.
	for j in 3:
		var x=-.533+1.555*j
		r.box(x,1.975,-7.606,1.523,1.665,.116,r.cedar)
		r.box(x,1.98,-7.54,1.45,1.566,.08,navy)
		for edge in [-.711,.711]:r.box(x+edge,1.967,-7.421,.071,1.68,.26,r.board)
		for k in 3:
			var y=1.251+.427*k
			r.box(x,y,-7.4,1.446,.045,.305,r.board)
			for i in 4:
				var v=posmod(i*7+j*4+k*2,11)
				if v>=8:continue
				var h=.126+.069*(v%3)
				var u=x-.47+.317*i
				r.box(u,y+.026+h*.5,-7.412,.292,h,.234,[haze,sea,r.brass,r.cloth][v%4])
				r.box(u,y+.053+h*.5,-7.289,.169,.057,.021,r.paper)
		r.box(x,2.61,-7.441,1.328,.222,.145,r.tea)
		p.sign_text(["КАТУШКИ","ЛЕСКА","ПАТРОНЫ"][j],Vector3(x,2.608,-7.349),.139)
	# Folding scales and floats in the daylight at the eastern window.
	r.box(6.11,.679,-2.715,.621,.086,.543,navy)
	r.box(6.347,.924,-2.717,.084,.507,.169,r.iron)
	p.tube(Vector3(6.178,1.142,-2.717),.214,.108,r.linen,false,Vector3.RIGHT)
	p.strut(Vector3(6.11,1.145,-2.717),Vector3(6.106,1.202,-2.831),.027,terracotta)
	for k in range(4):
		var d=-4.75+k*.413
		r.box(6.847,1.539,d,.121,1.552,.343,r.board)
		for j in 5:
			if j==3 and k==1:continue
			var y=1.032+.254*j
			r.box(6.772,y,d,.094,.205,.061,r.paper if j!=2 else r.brass)
			r.box(6.767,y+.048,d,.108,.079,.089,terracotta if k%2 else sea)
	# The fish above the display is seen end-on from the street.
	var f=Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(6.788,2.051,-1.808))
	tile(f,0.,0.,.0,2.011,1.172,.089,r.tea)
	tile(f,0.,0.,.06,1.906,1.068,.095,navy)
	for i in 8:
		tile(f,-.47+.134*i,.119,.128,.14,.473-.046*absf(i-3.)**1.51,.053,r.paper if i%3 else haze)
	p.strut(f*Vector3(.346,.128,.141),f*Vector3(.708,.367,.141),.094,r.paper)
	p.strut(f*Vector3(.346,.128,.141),f*Vector3(.708,-.12,.141),.094,r.paper)
	tile(f,-.326,.171,.169,.073,.071,.036,navy)
	p.sign_text("ПРИМОРСК",f*Vector3(0.,-.32,.195),.212,"dcc486",-PI*.5)
	for j in 2:
		var d=-2.239-6.145*j
		r.box(-7.246,1.735,d,.128,3.298,.112,r.iron)
		r.box(-7.267,.668,d,.186,1.237,.205,coal)
		for y in [.743,1.067]:r.box(-7.278,y,d,.19,.166,.221,r.brass)
	r.box(-7.227,2.418,-5.441,.173,.112,8.757,r.iron)
	r.box(-7.257,2.531,-4.121,.237,.136,1.058,coal)
	r.box(-7.328,2.473,-4.121,.179,.086,.954,r.lamp)
	p.lamp(Vector3(-7.651,2.196,-4.119),"f5cc96",5.109,1.741)
	for j in range(3):
		var z=-5.197-j*.548
		r.box(-7.23,1.681,z,.121,.736,.509,faded)
		for k in 4:r.box(-7.306,1.502+k*.117,z,.045,.068,.394,r.iron)

func yard():
	# Two raised beds flank the rear seat. Each piece is kept inside a
	# surveyed rectangle so an old save can test the same footprint.
	for x in [-5.67,5.73]:
		var front=-21.837
		var side=signf(x)
		r.box(x,.226,front-.728,4.556,.424,1.454,faded,"stone")
		r.box(x,.447,front-.728,4.656,.129,1.533,r.linen)
		r.box(x,.514,front-.728,4.312,.037,1.309,coal)
		for j in 4:
			var u=x+(j-1.5)*1.078
			var h=.822+.32*sin(j*2.31+side)
			p.prop("bush02",Vector3(u,.454,front-.733+.114*sin(j)),h,side*1.887+j,false)
		r.box(x,.568,front-.733,4.332,.103,1.249,r.snow)
	# Rebuilt plank bench at the end of the passage.
	r.box(.0,.266,-22.984,2.876,.531,.61,navy,"wood")
	for j in 4:r.box(0.,.542,-22.744-j*.164,2.985,.078,.148,r.board)
	for j in 3:r.box(.0,.709+j*.163,-23.295,3.,.136,.076,r.board)
	for x in [-1.33,1.33]:
		r.box(x,.533,-23.362,.079,1.066,.088,coal)
		r.box(x,.622,-22.913,.092,.268,.067,coal)
		r.box(x,.791,-23.001,.119,.097,.643,navy)
	r.box(0.,.618,-22.988,3.,.089,.674,r.snow)
	# Garden lights share the concrete bed footprint.
	for x in [-3.77,7.468]:
		r.box(x,2.084,-23.136,.092,3.466,.117,navy)
		p.strut(Vector3(x,3.771,-23.136),Vector3(x,3.855,-22.411),.091,navy)
		r.box(x,3.788,-22.425,.446,.154,.344,coal)
		r.box(x,3.696,-22.412,.366,.077,.279,r.lamp)
	p.lamp(Vector3(-3.79,3.422,-22.368),"fbc98e",6.89,2.65)
	r.box(2.546,1.779,-23.671,1.29,1.193,.096,navy)
	r.box(2.546,1.787,-23.598,1.196,1.105,.049,r.board)
	p.sign_text("ВЫХОД",Vector3(2.546,2.118,-23.55),.186)
	for j in [0,1,2,3]:
		var at=Vector3(2.121+.283*j,1.73-.071*(j%2),-23.56)
		r.box(at.x,at.y,at.z,.223,.441,.044,r.paper if j%3 else haze)
		for k in 4:r.box(at.x,at.y+.133-k*.046,at.z+.029,.169,.017,.021,coal)
	# Low light on the alley side doubles as a wayfinding mark from the quay.
	r.box(8.713,2.376,-1.211,.42,.123,.495,navy)
	r.box(8.777,2.273,-1.211,.191,.139,.358,r.lamp)
	p.lamp(Vector3(9.074,2.104,-1.3),"ffd397",4.504,1.75)

# Counter and booth at the port café. Plates and ceramics stay on the
# shelves. All food and tools on the prep board and bar are inventory.
func service_counter():
	var lighting=preload("res://house_light.gd")
	var z=r.z
	var milk=z.coating("e2d6b6","enamel")
	var fern=z.coating("719689","oil")
	var pale=z.coating("bcab87","linen")
	var metal=z.surf("847861","zinc")
	# Pale ceramic splashback with an enamel lip. Leave the menu unobscured.
	r.box(-4.797,1.365,-7.559,6.568,.769,.033,z.surf("b1b09a","tile"))
	r.box(-4.797,1.777,-7.538,6.584,.067,.062,r.board)
	for i in 6:
		var x=-7.27+i*.527
		r.box(x,.491,-6.695,.489,.75,.038,r.board if i%3 else r.cedar)
		r.box(x,.753,-6.648,.195,.028,.057,r.brass)
	# A strip lamp over the butcher block. Mugs sit on brackets and the
	# work light falls across the steel, without a glow on the tool itself.
	r.box(-7.411,1.947,-7.361,1.055,.055,.366,r.board)
	r.box(-7.411,1.895,-7.247,.767,.067,.12,r.ink)
	r.box(-7.411,1.853,-7.234,.631,.027,.084,r.lamp)
	lighting.pool(p,Vector3(-7.391,1.811,-7.234),Vector3(-6.973,1.006,-7.008),"ffdfab",2.57,1.976,49.)
	for x in [-7.789,-7.032]:
		p.strut(Vector3(x,1.728,-7.553),Vector3(x,1.926,-7.207),.027,metal)
	for j in 3:
		p.prop("mug",Vector3(-7.739+j*.275,1.978,-7.34),.163-j*.011,.32+j*1.18,false)
	r.box(-7.481,2.241,-7.209,.953,.04,.036,metal)
	for x in [-7.852,-7.108]:r.box(x,2.241,-7.366,.029,.031,.332,metal)
	# Perforated draining tray and the arms of the bar's two brass levers.
	for x in 13:r.box(-5.863+.111*x,1.079,-6.917,.024,.014,.348,metal)
	for x in [-5.807,-4.577]:
		r.box(x,1.476,-6.846,.022,.051,.126,r.brass)
		p.tube(Vector3(x,1.466,-6.779),.047,.12,r.ink,false,Vector3.BACK)
	# Tea towel on its own rail beside the urns.
	r.box(-1.573,1.787,-5.956,.046,.045,1.143,metal)
	for d in [-6.492,-5.415]:r.box(-1.453,1.787,d,.238,.049,.043,metal)
	for j in 8:
		var x=-1.577-.018*sin(j*2.173)
		r.box(x,1.505,-5.731-j*.078,.043,.581-.009*(j%3),.081,pale)
		r.box(x-.026,1.291,-5.731-j*.078,.015,.036,.081,terracotta)
	# The east booth looks toward the water. A framed timetable and a
	# little brass sconce keep the corner distinct from the kitchen.
	z.windows.picture(z,p,"timetable",Vector3(-1.371,2.016,-4.358),.825,1.1,-PI*.5)
	p.box(Vector3(-7.945,2.898,-4.661),Vector3(.162,.079,.62),metal)
	for d in [-4.894,-4.414]:r.box(-8.067,2.909,d,.212,.031,.031,metal)
	r.box(-7.933,2.853,-4.661,.116,.024,.532,r.lamp)
	lighting.pool(p,Vector3(-7.815,2.782,-4.659),Vector3(-8.071,1.936,-4.659),"ffcf92",1.072,2.293,49.)
	lighting.pool(p,Vector3(-4.875,2.985,-6.838),Vector3(-4.963,2.248,-7.44),"ffe0b1",2.284,2.847,63.)
	z.windows.cloth.hang(z,p,Vector3(-3.04,2.663,-.448),2.692,1.733,"ae7360",1)
	# Corner seats, a red woven doormat and enamel napkin holders.
	r.box(-5.613,.034,-1.222,1.936,.016,1.158,z.surf("895848","cloth"))
	for x in [-6.454,-6.403,-4.827,-4.778]:r.box(x,.045,-1.222,.017,.009,1.147,pale)
	for at in [Vector3(-7.696,.835,-2.583),Vector3(-2.261,.835,-1.869)]:
		p.box(at+Vector3(0.,.014,0.),Vector3(.182,.028,.103),fern)
		for side in [-1.,1.]:p.box(at+Vector3(0.,.051,side*.042),Vector3(.18,.071,.017),r.brass)
		for i in 4:p.box(at+Vector3(.003*i,.076,.011*i-.016),Vector3(.136,.121,.009),milk,"",.053*i)
	for j in 4:
		var x=-3.326+j*.471
		r.box(x,.824,-3.854,.429,.333,.042,r.cloth)
		p.tube(Vector3(x,.802,-3.824),.022,.018,r.brass,false,Vector3.BACK)
	# Short brass lip at the upper dado and a stained cornice along the
	# rear wall. No new collision or physics bodies in either aisle.
	for x in [-8.046,-1.489]:
		r.box(x,3.26,-3.891,.141,.154,7.383,r.cedar)
		r.box(x,1.313,-3.882,.032,.021,7.015,r.brass)
	r.box(-4.791,3.26,-7.501,6.768,.154,.164,r.cedar)
