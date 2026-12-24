extends Control
# A heading-up street plan. Cache static geometry once, then draw it in player space.
const Pixel = preload("res://pixel.gd")
const MAP = Vector2(220,116)
const HERE = Vector2(110,65)
const INK = Color("101522")
const Route=preload("res://south_chart.gd")
const North=preload("res://housing_chart.gd")
const COLORS = [Color("71edbc"),Color("ffe279"),Color("76d7ff"),Color("ffad81")]
const NAMES = ["生命","体力","水分","饱腹"]
var game
var expanded=false
var blocks=[]
var north=[]
var freight=[]
var trees=[]
var detail:StyleBoxFlat
var origin=Vector2.ZERO
var heading=0.0
var zoom=4.0
var house_level=0
var occupied=[]
var values=[100,100,100,100]
var camp_at=Vector2.ZERO
var fire_on=false
var camp_exists=false
var hut_stove={"on":false}
var hut_lit=false
var plant_lit=false
var powered=false

func setup(g,inventory=false):
	game=g
	expanded=inventory
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	position=Vector2(59,692) if expanded else Vector2(39,594)
	size=Vector2(360,50) if expanded else MAP+Vector2(0,25)
	clip_contents=not expanded
	detail=StyleBoxFlat.new()
	detail.bg_color=Color("101320ba")
	detail.set_corner_radius_all(4)
	if not expanded:
		# Keep the live stove dictionary. Its position is the firebox front.
		for stove in g.life.stoves:
			if North.Hut.BOUNDS.has_point(xz(stove.p)):
				hut_stove=stove
				break
		for node in g.zone.get_children():
			if not node is Node3D:continue
			var id=String(node.get_meta("street_asset",""))
			if id.begins_with("Building") or id.begins_with("Cargo") or id.begins_with("busstop") or id.begins_with("car"):
				var footprint=node.transform*g.zone.bounds(node)
				var plots=freight if node.position.z>31. else blocks
				if node.position.z < -21.:plots=north
				plots.append(Rect2(xz(footprint.position),xz(footprint.size)))
			elif id.begins_with("tree") or id.begins_with("pine"):
				trees.append(xz(node.position))
	refresh()

func xz(point:Vector3)->Vector2:
	return Vector2(point.x,point.z)

func locate(point:Vector2)->Vector2:
	return HERE+(point-origin).rotated(heading)*zoom

func refresh():
	var new_values=[int(game.hp),int(game.energy),int(game.hydration),int(game.food)]
	var next=xz(game.pawn.position)
	var site=xz(game.wild.camp.position)
	var active=game.wild.fuel>0
	var level=North.level_at(game.pawn.position)
	var scale_to=8.0 if game.inside() or Route.HALL.has_point(next) or level>0 or North.Hut.BOUNDS.has_point(next) else 4.0
	if new_values==values and next==origin and heading==game.yaw and zoom==scale_to and camp_at==site and fire_on==game.wild.burning and camp_exists==active and level==house_level and hut_lit==hut_stove.on and plant_lit==game.life.stoves[11].on and powered==game.zone.beacons.powered:return
	powered=game.zone.beacons.powered
	hut_lit=hut_stove.on
	plant_lit=game.life.stoves[11].on
	house_level=level
	origin=next
	heading=game.yaw
	zoom=scale_to
	camp_at=site
	camp_exists=active
	fire_on=game.wild.burning
	values=new_values
	queue_redraw()

func block(r:Rect2,fill:Color):
	draw_rect(r.grow(.25),Color("151c26"))
	draw_rect(r,fill)
	if r.size.x>3 and r.size.y>3:
		draw_rect(r.grow(-.42),Color("353947"),false,.21)
		draw_line(r.position,Vector2(r.end.x,r.position.y),Color("989092"),.23)

func plan():
	draw_rect(Rect2(Vector2.ZERO,MAP),Color("131c28ec"))
	draw_set_transform(HERE-origin.rotated(heading)*zoom,heading,Vector2.ONE*zoom)
	draw_rect(Route.BOUNDS,Color("2c3c40df"))
	draw_rect(North.NORTH,Color("2c3c40df"))
	draw_rect(North.WEST,Color("2c3c40df"))
	for pt in trees:
		if pt.distance_squared_to(origin)<1250:
			draw_circle(pt,.95,Color("355650"))
			draw_circle(pt,.59,Color("416059"))
	for side in [-1,1]:
		for i in 5:
			var x=-32.5+13*i
			var lot=Rect2(x, -9.6 if side<0 else 17.5,13,16.5 if side<0 else 13.5)
			draw_rect(lot.grow(-.36),Color("383b45d9"))
			draw_rect(lot.grow(-.36),Color("51535c"),false,.15)
			draw_rect(Rect2(x-.45,3.9 if side<0 else 15.7,.91,4.9),Color("83818a"))
	draw_rect(Rect2(-40,7.32,80,9.66),Color("676873"))
	draw_rect(Rect2(-40,8.52,80,7.26),Color("1d202c"))
	draw_rect(Rect2(-40,8.84,80,6.62),Color("c7c3c1"))
	for i in range(-13,14):
		draw_line(Vector2(i*3.,12.15),Vector2(i*3.+1.44,12.15),Color("837f80"),.22)
	for x in [-19.5,19.5]:
		for i in 5:draw_rect(Rect2(x-.5,9.4+i*1.25,1.,.6),Color("ede9de"))
	if origin.y>-21:Route.south(self,freight,false)
	if origin.y<42:North.draw(self,origin,false,house_level)
	for sector in [blocks,north]:
		for r in sector:
			if not r.grow(34.).has_point(origin):continue
			block(r,Color("777782") if r.size.y>3 else Color("49536a"))
	block(Rect2(-4.05,-4.,8.1,8.),Color("9e918b"))
	draw_rect(Rect2(-1.59,4.,1.18,3.34),Color("6f7076"))
	for i in 6:draw_line(Vector2(-1.62,4.2+i*.52),Vector2(-.34,4.2+i*.52),INK,.18)
	draw_rect(Rect2(1.36,3.73,1.37,3.71),Color("e6d9c9"))
	draw_line(Vector2(9.95,18.4),Vector2(18.3,18.4),Color("9c9289"),.2)
	if zoom>4:
		for shelf in [Rect2(-3.8,-3.73,1.,6.4), Rect2(.66,-.82,2.08,1.04),Rect2(-.16,-3.73,1.,.59)]:
			draw_rect(shelf,Color("514b54"))
	draw_set_transform(Vector2.ZERO)
	draw_colored_polygon(PackedVector2Array([HERE,HERE+Vector2(-27,-49),HERE+Vector2(27,-49)]),Color("fff4e92e"))
	var north=Vector2.UP.rotated(heading)
	var edge=north*(1./maxf(absf(north.x)/98.,absf(north.y)/47.))+MAP*.5
	occupied=[edge,HERE]
	var in_plant=North.PLANT.BOUNDS.has_point(origin)
	var in_hut=North.Hut.BOUNDS.has_point(origin)
	var stove_color=Color("ff975e") if hut_lit else Color("cbc4af")
	var station_color=Color("ff975e") if plant_lit else Color("cbc4af")
	if house_level>0 or in_hut or in_plant:
		# Keep the room tab clear of the rotating north mark.
		var width=88 if in_plant else 72 if in_hut else 31
		var tab=Vector2(8 if edge.x>MAP.x*.5 else MAP.x-width-8,7)
		var caption=str(house_level)+"F"
		if in_plant:caption="供暖站 有火" if plant_lit else "供暖站 无火"
		if in_hut:caption="暖屋 有火" if hut_lit else "暖屋 无火"
		draw_rect(Rect2(tab,Vector2(width,18)),INK)
		draw_rect(Rect2(tab,Vector2(3,18)),station_color if in_plant else stove_color if in_hut else COLORS[0])
		draw_string(Pixel.face(),tab+Vector2(8,13),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color.WHITE)
		for x in range(8,width,14):occupied.append(tab+Vector2(x,9))
	pin(North.PLANT_GATE,"shop",Color("a7eed0"))
	pin(North.PLANT_FIRE,"fire",station_color)
	pin(North.HUT_DOOR,"shop",Color("a7eed0"))
	pin(North.HUT_STOVE,"fire",stove_color)
	for pump in game.zone.pumps:pin(xz(pump.point),"well",COLORS[2])
	if camp_exists:pin(camp_at,"fire",Color("ff975e") if fire_on else Color("cbc4af"))
	if zoom<8:pin(Vector2.ZERO,"shop",Color("f9d890"))
	pin(Vector2(-7.2,17.859),"stop",Color("f4ede3"))
	pin(Route.POST.get_center(),"post",Color("ffcb8f"))
	pin(Route.TOWER,"tower",Color("d7e0e3"))
	pin(Route.YARD,"yard",Color("ffcb8f"))
	pin(Route.HALL.get_center(),"station",Color("ffcb8f"))
	pin(North.SHELTER,"stop",Color("f4ede3"))
	pin(North.PYLON,"power",Color("ffe279"))
	pin(North.STACK,"stack",Color("ffad81"))
	pin(game.zone.beacons.SITE,"power",Color("a7eed0") if powered else Color("ffad81"))
	if house_level!=2:pin(North.DOOR,"flat",Color("a7eed0"))
	draw_circle(edge,8,INK)
	draw_string(Pixel.face(),edge.round()+Vector2(-3,4),"N",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color.WHITE)
	poly(HERE,[0,-11,9,9,0,6,-9,9],INK)
	poly(HERE,[0,-7,6,6,0,3,-6,6],Color("fffdf7"))
	draw_rect(Rect2(Vector2.ONE,MAP-Vector2(2,2)),Color("0c0e16e6"),false,2.)
	draw_rect(Rect2(Vector2(2,2),MAP-Vector2(4,4)),Color("ffffff48"),false,1.)

func poly(p:Vector2,coords:Array,col:Color):
	var points=PackedVector2Array()
	for i in range(0,coords.size(),2):points.append(p+Vector2(coords[i],coords[i+1]))
	draw_colored_polygon(points,col)

func droplet(p:Vector2,col:Color):
	poly(p,[0,-6,4,0,4,3,2,5,-2,5,-4,3,-4,0],col)

func pin(point:Vector2,kind:String,col:Color):
	var p=locate(point).round()
	if not Rect2(9,9,MAP.x-18,MAP.y-18).has_point(p):return
	for q in occupied:
		if p.distance_squared_to(q)<256:return
	occupied.append(p)
	draw_circle(p,8,INK)
	match kind:
		"post":
			draw_line(p+Vector2(-4,3),p+Vector2(4,-3),col,3.)
			draw_line(p+Vector2(-4,-3),p+Vector2(-4,5),col,2.)
		"station":
			for i in [-1,1]:draw_line(p+Vector2(3*i,-5),p+Vector2(3*i,5),col,1.5)
			for i in [-3,0,3]:draw_line(p+Vector2(-5,i),p+Vector2(5,i),col,1.5)
		"tower":
			poly(p,[-5,-5,5,-5,5,-1,0,2,-5,-1],col)
			draw_line(p,p+Vector2(0,5),col,2.)
		"power":
			poly(p,[0,-6,5,-6,1,-1,5,-1,-3,7,-1,1,-5,1],col)
		"stack":
			poly(p,[-2,-5,2,-5,4,5,-4,5],col)
			draw_line(p+Vector2(-3,-2),p+Vector2(3,-2),INK,1.5)
		"flat":
			draw_rect(Rect2(p-Vector2(5,5),Vector2(10,10)),col)
			for x in [-3,1]:
				for y in [-3,1]:draw_rect(Rect2(p+Vector2(x,y),Vector2(2,2)),INK)
		"yard":
			draw_rect(Rect2(p-Vector2(5,4),Vector2(10,8)),col)
			for i in [-2,2]:draw_line(p+Vector2(i,-3),p+Vector2(i,3),INK,1.5)
		"well":droplet(p,col)
		"shop":poly(p,[-6,0,0,-5,6,0,4,0,4,4,1,4,1,1,-1,1,-1,4,-4,4,-4,0],col)
		"stop":
			draw_rect(Rect2(p-Vector2(4,5),Vector2(8,10)),col)
			draw_rect(Rect2(p-Vector2(3,3),Vector2(6,4)),INK)
			for dx in [-2,2]:draw_circle(p+Vector2(dx,3),1,INK)
		"fire":poly(p,[-4,4,-5,-2,-2,0,0,-6,2,-1,4,-3,5,2,3,5],col)

func symbol(i:int,p:Vector2,c:Color):
	match i:
		0:poly(p,[-6,-3,-4,-5,-2,-5,0,-3,2,-5,4,-5,6,-3,6,0,0,6,-6,0],c)
		1:poly(p,[0,-6,5,-6,1,-1,5,-1,-3,7,-1,1,-5,1],c)
		2:droplet(p,c)
		3:
			draw_circle(p+Vector2(-2,1),3.9,c)
			draw_circle(p+Vector2(2,1),3.9,c)
			draw_line(p+Vector2(0,-3),p+Vector2(3,-6),c,2.)

func _draw():
	if expanded:draw_style_box(detail,Rect2(Vector2.ZERO,size))
	else:
		plan()
		draw_rect(Rect2(0,MAP.y,MAP.x,25),Color("10131bee"))
	for i in 4:
		var v=clampi(values[i],0,100)
		var c=COLORS[i] if v>25 else Color("ff5369")
		var x=(12+90*i) if expanded else (6+54*i)
		var y=16 if expanded else 128
		symbol(i,Vector2(x+6,y),c)
		if expanded:
			draw_string(Pixel.face(),Vector2(x+17,21),NAMES[i]+" "+str(v),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color.WHITE)
		var r=Rect2(x if expanded else x+16,33 if expanded else y-2,67 if expanded else 31,5)
		draw_rect(r,Color("474a53"))
		r.size.x=roundf(r.size.x*v*.01)
		draw_rect(r,c)
