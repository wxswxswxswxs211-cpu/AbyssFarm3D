extends "res://coast_sites.gd"
# The evidence counters, hunting shelters and quartermaster's sheds are
# streamed with their own floors. Inventory objects survive unloading.
const Camp=preload("res://air_detachment.gd")
const Book=preload("res://arsenal_book.gd")
const Terrain=preload("res://coast_plan.gd")
const PLACES=[
	["机场警备棚",2975.,735.],["东站警务点",347.,-12.],
	["滨海扣押库",4506.,1476.],["寒湾军需仓",6387.,-3288.],
	["白桦射击社",-1219.,-12.],["高地猎人站",1180.,-3200.],
	["牧场老枪行",-3882.,3990.],["矿口保卫处",-6540.,-1908.],
	["林缘收藏室",-179.,-33.],["机场西备勤棚",2709.,742.]
]
# Supply profiles use the physical fixtures of the room. Two unobstructed
# paths cross the site, even with the long guns laid across a workbench.
const FIELD=[0,9]
const DUTY=[1,2,7]
const LODGE=[5,8]
const SHOP=[4,6]
const STORE=[3]
const LEVELS=[
	[.74,.514,.745,.803,.66,.837,.473,.521],
	[.91,1.18,.881,.816,.661,.85,.99,.515],
	[.756,.927,.94,.533,.847,.816,.87,1.146],
	[.562,.767,1.08,.532,.733,.582,.954,.712],
	[.98,.98,.825,.91,.742,.834,.834,1.06],
	[.527,.813,.813,.625,.722,.53,.525,.941],
	[1.083,.781,.899,.643,.726,.902,.902,.951],
	[.685,.658,1.03,.92,1.014,.83,.57,.741],
	[.785,.82,.774,.829,.501,.756,1.01,.543],
	[.594,.775,.775,.507,.917,.462,.887,.883]
]
# Distance from the aisle to each of the two sides. Never stack two
# pickups behind each other on a single ray from a standing player.
const ROWS=[
	[2.53,2.26,2.45,1.63,1.63,1.71,1.73,2.38],
	[1.49,2.69,2.69,2.69,2.41,1.45,1.45,2.54],
	[2.652,1.59,1.59,2.512,2.63,1.48,1.48,1.73],
	[2.25,2.48,2.48,2.51,2.23,2.42,1.53,1.54],
	[2.625,2.625,1.637,1.637,1.73,1.83,1.83,1.83],
	[1.51,2.573,2.573,1.771,1.47,2.48,2.48,2.46],
	[1.79,1.79,2.59,2.59,2.45,1.55,1.55,2.42],
	[2.55,2.55,1.65,1.65,2.44,1.449,1.449,1.76],
	[2.56,2.552,1.69,2.49,1.52,2.31,2.51,1.58],
	[2.6,1.706,1.706,1.66,1.726,2.481,2.504,1.548]
]
var spots={}
var benches={}
var nodes={}
var anchors=[]

var scales={}

func setup(g):
	preload("res://armorer_mesh.gd").new().build(g.zone)
	scales.clear()
	# A magazine's long dimension is often Z. Using the legacy nominal
	# length for Y enlarged the loose part compared to the seated one.
	for key in Book.model_ids()+g.guns.Line.CLIPS:
		if key in scales:continue
		var sample=g.zone.make_asset(key)
		scales[key]=g.zone.bounds(sample).size.y
		sample.free()
	for id in g.WORLD:
		var key=g.WORLD[id][1]
		if key in g.guns.Line.CLIPS:g.WORLD[id][3]=scales[key]
	for i in PLACES.size():
		var site=PLACES[i]
		anchors.append(Vector3(site[1],Terrain.height(site[1],site[2]),site[2]))
		benches[i]=[]
	for id in Book.GUNS:
		var row=Book.GUNS[id]
		var n=row[Book.SITE]
		var pos=benches[n].size()
		var col=pos%4
		var left=col<2
		var x=(-3.46+col*2.01) if left else (1.45+(col-2)*2.01)
		var at=Vector3(x,LEVELS[n][pos],ROWS[n][pos]*(-1. if pos<4 else 1.))
		benches[n].append([at,id])
		var base=anchors[n]+at
		var reach=1. if pos<4 else -1.
		var hand=Book.hand(id)
		var side=-1. if posmod(n+pos*5,4)<2 else 1.
		var jitter=sin(float(id.hash()%128))
		spots[id]=base+Vector3(-side*(.251 if hand else .115),0.,reach*(.07+jitter*.039))
		g.kit.add(id,row[Book.LABEL],id,scales[id],"world",spots[id],"" if Book.hand(id) else "back1")
		var mag=Book.mag(id)
		if mag:
			var clip=id+"_clip"
			spots[clip]=base+Vector3(side*(.144 if hand else .695),0.,reach*(.197-jitter*.064))
			g.kit.add(clip,row[Book.LABEL]+(" 弹箱" if mag in ["m_belt","m_link"] else " 弹鼓" if mag in ["m_drum","m_vaiga"] else " 弹匣"),mag,scales.get(mag,.096),"world",spots[clip])
		var box_id=id+"_box"
		var supply=Book.box(id)
		spots[box_id]=base+Vector3(side*(.41 if hand else .7),0.,-reach*(.177+jitter*.076))
		g.kit.add(box_id,Book.AMMO[Book.caliber(id)][0]+(" 束" if Book.action(id)=="bow" else " 弹药盒"),supply,scales.get(supply,.104),"world",spots[box_id])

func adapt(d):
	if d.version==3:return true
	if not d.get("scene") is Dictionary or not d.scene.get("drops") is Dictionary:return false
	var current=d.has("guns") and d.guns.size()==4 and d.guns[2].has("rack")
	for id in spots:
		if not current:
			if id in d.items or id in d.scene.drops:return false
			d.items[id]="world"
			var a=spots[id]
			d.scene.drops[id]=[a.x,a.y,a.z]
		if not d.items.get(id) is String or ((d.items[id]=="world")!=d.scene.drops.has(id)):return false
		if id in Book.GUNS and d.items[id]=="used":return false
	return true

func sync(g):
	# The visible magazine in a receiver belongs to the same inventory
	# slot as the one written to the save file, also on the character's back.
	for id in Book.GUNS:
		var unit=g.guns.ammo[2].rack[id]
		var bolt=Book.action(id)=="bow"
		if not bolt and not Book.mag(id):continue
		var show=unit.rounds>0 if bolt else not unit.mag.is_empty()
		var i=g.kit.BACK_ITEMS.find(id)
		var targets=[g.drops.get(id)]
		if i>=0 and i<g.kit.back.size():targets.append(g.kit.back[i])
		for target in targets:
			if not is_instance_valid(target) or target.get_meta("well",-1)==int(show):continue
			target.set_meta("well",int(show))
			var child=target.find_child("Quarrel" if bolt else "Mag1",true,false)
			if child:child.visible=show
			if bolt:preload("res://bow_line.gd").display(target,id,show)

func stream(g,pos):
	for i in anchors.size():
		var anchor=anchors[i]
		var dist=pos.distance_squared_to(Vector2(anchor.x,anchor.z))
		if dist>204.*204. and nodes.has(i):
			nodes[i].free()
			nodes.erase(i)
		if dist>165.*165. or nodes.has(i):continue
		p=Props.new()
		p.name="Stockhouse"+str(i)
		g.zone.add_child(p)
		nodes[i]=p
		p.position=anchor
		p.setup(g.zone)
		palette(g.zone,i)
		stand(g,i)
		Camp.build(self,i)
		p.finish()
		for body in p.find_children("*","StaticBody3D",true,false):body.force_update_transform()

func roofs(bounds,pos):
	for n in nodes:
		var a=anchors[n]
		if n==0:Camp.canopies(bounds,a)
		if pos.distance_squared_to(Vector2(a.x,a.z))<2000.:bounds.append(Rect2(a.x-5.04,a.z-3.35,10.08,6.7))

func stand(g,i):
	var forest=i in LODGE
	var stock=i in FIELD or i in STORE
	var tint=["586050","425462","63564c","475c65","865f42","774f38","814b36","505962","6b4c38","66694b"][i]
	var coat=g.zone.surf(tint,"wood" if forest else "steel")
	var fabric=g.zone.surf("786551" if forest else "666d5e" if stock else "6c6351","cloth")
	var deck=bark if forest else slab
	var pane=g.zone.surf("86a9b3").duplicate()
	pane.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	pane.albedo_color=Color(.47,.57,.62,.21)
	pane.roughness=.24
	pane.metallic=.22
	box(0,-.174,0,10.38,.466,6.96,deck,"wood" if forest else "concrete")
	box(0,1.68,-3.34,10.1,3.28,.135,coat if stock or forest else pearl,"wood" if forest else "metal")
	box(0,2.72,-3.22,9.94,.098,.142,trim)
	for side in [-1.,1.]:
		var x=side*4.98
		if stock and i!=3:
			box(x,.55,0,.115,1.026,6.66,coat,"wood")
			box(x,2.604,0,.09,1.275,6.66,coat,"wood")
			box(x,1.52,0,.054,.921,6.62,pane,"glass")
		else:
			box(x,.607,0,.132,1.16,6.66,coat,"wood")
			box(x,2.92,0,.132,.787,6.66,coat if forest else pearl,"wood")
			box(x,1.853,0,.05,1.37,6.63,pane,"glass")
			box(x,1.19,0,.25,.067,6.65,trim)
		for j in 5:
			box(x,1.692,-3.29+j*1.631,.167,3.317,.14,bark if forest else iron,"metal")
		for j in 4:
			p.strut(Vector3(4.86*side,2.47,-3.2+2.11*j),Vector3(4.13*side,3.13,-3.2+2.11*j),.096,iron)
		if forest or i in FIELD:
			var slope=.304 if forest else .17
			var frame=Basis(Vector3.RIGHT,side*slope)
			var centre=Vector3(0.,3.29+slope*1.836,1.834*side)
			p.block(centre,Vector3(10.92,.123,3.832),"wood",frame)
			p.bucket(coat).append(Transform3D(frame.scaled_local(Vector3(10.93,.122,3.846)),centre))
			for j in 13:
				var q=Vector3((j-6.)*.87,.062,0.)
				p.strut(centre+frame*(q+Vector3(0,0,-1.95)),centre+frame*(q+Vector3(0,0,1.95)),.074,iron if forest else fabric)
			p.strut(Vector3(-5.51,3.23,3.67*side),Vector3(5.51,3.23,3.67*side),.166,iron)
		if stock:
			box(side*4.798,1.537,3.295,.398,3.074,.168,iron,"metal")
			if i==3:
				box(side*3.687,1.515,3.39,2.176,2.939,.158,slate,"metal")
				for j in 13:box(side*(2.67+.173*j),1.527,3.491,.086,2.874,.068,coat)
				for j in 5:box(side*3.697,.36+j*.5,3.543,2.034,.025,.043,trim)
			else:
				var x0=side*(4.41 if i==0 else 4.534)
				box(x0,1.534,3.35,.58,3.012,.432,coat,"metal")
				for j in 3:box(x0,1.291+j*.277,3.598,.599,.098,.066,trim)
		elif forest:
			box(side*3.041,1.475,3.31,3.971,2.906,.157,coat,"wood")
			for j in 14:
				box(side*3.047,.159+j*.208,3.401,3.956,.019,.032,bark)
			box(side*1.097,1.446,3.32,.154,2.873,.343,bark,"wood")
			box(side*3.34,1.94,3.423,1.756,1.194,.063,trim)
			box(side*3.34,1.94,3.46,1.6,1.062,.064,window)
			for j in [-1.,0.,1.]:box(side*3.34+j*.387,1.94,3.512,.046,1.089,.043,bark)
			box(side*3.34,1.925,3.513,1.674,.042,.051,bark)
			p.strut(Vector3(side*1.23,2.53,3.463),Vector3(side*2.31,3.174,3.777),.113,bark)
		else:
			box(side*3.037,.43,3.315,3.92,.762,.19,brick,"concrete")
			box(side*3.037,.823,3.316,3.96,.08,.29,trim)
			box(side*3.037,1.798,3.307,3.88,1.905,.054,pane,"glass")
			for j in 4:box(side*(1.091+1.292*j),1.828,3.306,.101,2.045,.14,coat,"metal")
			if i in DUTY:
				for j in 18:box(side*(1.148+.222*j),1.78,3.437,.029,1.884,.034,iron)
				for j in [1.32,2.263]:box(side*3.037,j,3.44,3.95,.032,.046,iron)
			else:
				var awn=Basis(Vector3.RIGHT,.316)
				for j in 12:
					p.bucket(coat if j%3!=1 else fabric).append(Transform3D(awn.scaled_local(Vector3(.339,.066,1.47)),Vector3(side*(1.19+j*.337),2.611,3.953)))
					box(side*(1.19+j*.337),2.315,4.65,.339,.177,.045,coat if j%3!=1 else trim)
	if i not in LODGE and i not in FIELD:
		box(0,3.315,0,10.69,.155,7.38,slab,"metal")
		box(0,3.459,0,10.204,.133,6.78,coat,"metal")
		p.prop("Ventilation_2",Vector3(-2.79,3.528,-1.54),.897,.26,true)
	else:
		for x in [-4.914,-2.71,.0,2.71,4.914]:
			box(x,3.107,0,.112,.179,6.654,bark if forest else iron)
			for side in [-1.,1.]:p.strut(Vector3(x,3.116,3.247*side),Vector3(x,3.8 if forest else 3.613,0),.123,bark if forest else iron)
		if forest:
			box(-2.86,3.983,-1.743,.466,1.582,.484,brick)
			box(-2.86,4.734,-1.743,.6,.102,.59,slab)
			box(-2.86,4.837,-1.743,.39,.155,.39,ink)
	var sign=trim if stock else bark if forest else coat
	box(0,3.009,3.31,10.204,.611,.188,sign,"metal")
	box(.0,3.27,3.433,10.147,.049,.078,iron)
	box(.0,2.756,3.433,10.147,.054,.078,iron)
	var titles=["КПП   04","ДЕЖУРНАЯ ЧАСТЬ","СКЛАД УЛИК","СКЛАД   07","СТРЕЛКОВЫЙ КЛУБ","ЕГЕРЬ","ОХОТНИК","ОХРАНА","СТАРАЯ ЗАИМКА","РЕЗЕРВ   02"]
	p.sign_text(titles[i],Vector3(0,3.016,3.471),.311,"323938" if stock else "e3d8c0")
	for x in [-3.48,.0,3.48]:
		if forest:
			p.tube(Vector3(x,2.772,.0),.219,.122,iron)
			p.tube(Vector3(x,2.682,.0),.148,.102,bulb)
			p.strut(Vector3(x,2.76,0.),Vector3(x,3.406,0.),.018,ink)
		else:
			box(x,2.976,0,1.2,.079,.19,iron)
			box(x,2.925,0,1.167,.037,.134,bulb)
		p.lamp(Vector3(x,2.47,-.31),"ffdab1" if forest else "d2dce3",4.87,1.28 if forest else 1.135,.77)
	# Identify the room from its fittings, without labels on every pickup.
	if i in DUTY:
		box(.0,1.627,-3.224,1.643,1.22,.072,coat)
		for j in 4:
			for k in 2:box(-.558+j*.347,1.42+k*.418,-3.167,.278,.33,.011,trim if (j+k)%2==0 else pearl)
		p.prop("wall_clock",Vector3(1.212,2.092,-3.103),.467,0.,false)
	elif stock:
		for j in 7:
			box(-4.11+j*1.37,1.336,-3.224,.12,2.604,.162,iron)
		for j in [1.916,2.271]:
			box(.0,j,-3.15,9.8,.077,.216,slate)
		p.sign_text("№  "+str(i+1).pad_zeros(2),Vector3(.0,2.478,-3.21),.311,"d7caae")
	elif not forest:
		for n in 10:box(.0,.52+n*.203,-3.245,9.94,.026,.064,bark)
		for n in range(-3,4):box(n*1.42,1.481,-3.194,.057,2.25,.113,iron)
	else:
		for k in 15:box(.0,.17+k*.184,-3.254,9.92,.036,.041,bark)
		for k in 5:
			p.prop("logpiece",Vector3(3.135+k*.162,.064,-3.029),.43,.41*k,false)
	for j in benches[i].size():
		var row=benches[i][j]
		var at=row[0]
		furnish(i,j,at,row[1],deck,coat,fabric)

func furnish(i,j,at,id,deck,coat,fabric):
	var side=-signf(at.z)
	var x=at.x
	var z=at.z
	var top=at.y
	var store=i in STORE or i in FIELD
	var wall=absf(z)>2.1
	var chest=top<.724
	var small=Book.hand(id)
	var front=z+side*.447
	var plinth=bark if i in LODGE or chest else deck
	var backplate=iron if store else coat
	var support="wood" if chest or i in LODGE else "metal"
	box(x,top-.054,z,1.93,.097,.937,plinth)
	p.block(Vector3(x,(top+.059)*.5,z),Vector3(1.921,top-.059,.932),support)
	if not chest:
		for dx in [-.817,.817]:
			for dz in [-.379,.379]:box(x+dx,top*.5+.009,z+dz,.072,top-.11,.072,backplate)
		box(x,top-.147,front,1.895,.132,.038,backplate)
		box(x,.192,z,1.755,.044,.816,coat)
		if i in DUTY and j%2==0 or i in SHOP:
			for dx in [-.599,0.,.599]:
				box(x+dx,top*.5+.03,z,.589,top-.263,.851,coat)
				box(x+dx,top*.5+.116,front,.189,.046,.068,iron)
		else:
			if j%3!=1:p.prop("Box_wood",Vector3(x-.384,.216,z),minf(top-.38,.481),.016*j,false)
			if j%2:p.prop("Bags_1",Vector3(x+.412,.216,z),.329,-.651,false)
	else:
		box(x,(top-.044)*.5+.06,z,1.826,top-.153,.859,bark)
		for s in [-1.,1.]:
			box(x+s*.844,(top+.064)*.5,z,.076,top-.069,.952,backplate)
			box(x+s*.52,(top+.064)*.5,z,.043,top-.072,.973,iron)
		box(x,top-.142,z,1.742,.074,.912,plinth)
		box(x,top-.131,front+side*.023,.147,.118,.021,iron)
		if store:p.sign_text("Т "+str(i*12+j).pad_zeros(3),Vector3(x,top*.56,front+side*.014),.087,"c5c5a2",.0 if side>0. else PI)
	if not chest and (store or i in SHOP or i in DUTY):
		box(x,top-.003,z,1.819,.006,.852,fabric)
	else:
		box(x,top-.003,z,1.875,.006,.881,bark)
	if small:
		var s=1. if posmod(i+j*5,4)<2 else -1.
		if i in DUTY and j%2==0:
			p.prop("desk_phone",Vector3(x+s*.721,top,z-side*.17),.105,PI if side<0. else 0.,false)
		elif i in LODGE or i in SHOP:
			p.prop("books",Vector3(x+s*.731,top,z-side*.171),.159,.33,false)
		else:
			p.prop("paper_stack",Vector3(x+s*.735,top,z-side*.175),.026,.31,false)
	if wall and top>.727 and j<4 and i not in DUTY:
		box(x,1.83,z-.494,1.894,.082,.332,backplate)
		for dx in [-.826,.826]:box(x+dx,.94,z-.457,.047,1.85,.05,backplate)
		p.prop("Box_wood",Vector3(x-.593,1.878,z-.48),.288,.05,false)
		p.prop("paper_stack",Vector3(x+.167,1.872,z-.421),.091,-.105,false)
		for k in 3:box(x+.458+k*.077,1.996,z-.465,.07,.25,.147,trim if k%2==1 else coat)
	elif j<4 and not wall and j in [0,3]:
		var kind="book_case" if i in LODGE or i in SHOP else "Metal_cabinet_1"
		p.prop(kind,Vector3(x,.062,-2.864),1.925,.0,true)
		if i in DUTY or store:p.prop("file_cabinet_large_open",Vector3(x+(.699 if x<.0 else -.699),.063,-2.881),.714,PI,true)
