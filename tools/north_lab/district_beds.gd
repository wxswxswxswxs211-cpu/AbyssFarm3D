extends RefCounted
# Three cuts of vegetation. Draw cuts once, on district entry. Jobs receive
# the bytes and the local axes, never a scene node or a mutable town plan.
const Land=preload("res://coast_plan.gd")
const West=preload("res://west_layout.gd")
const Passage=preload("res://city_passage.gd")
const Flats=preload("res://port_blocks.gd")
const MOWN=1
const VERGE=2
const WILD=3
const SCALE=2.
var site:int
var center:Vector2
var bounds:Vector2
var axis:Vector2
var area:Rect2
var pitch:int
var cuts:PackedByteArray
var side:Rect2
var worn:PackedByteArray
var canvas:Image

func fill(box:Rect2,code=0):
	var rect=area.intersection(box)
	if not rect.has_area():return
	var a=Vector2i(((rect.position-area.position)*SCALE).floor())
	var b=Vector2i(((rect.end-area.position)*SCALE).ceil())
	canvas.fill_rect(Rect2i(a,b-a),Color(float(code)/255.,0.,0.))

# Serialise plain values only. This also avoids GPU readback on re-entry.
func snapshot():
	return [site,center,bounds,axis,area,pitch,cuts,side,worn]

func restore(row):
	site=row[0];center=row[1];bounds=row[2];axis=row[3];area=row[4]
	pitch=row[5];cuts=row[6];side=row[7];worn=row[8]

func survey(v):
	site=v.index
	center=v.center
	axis=Vector2.from_angle(-v.angle)
	for plot in Land.plots[Land.cell_at(center.x,center.y)]:
		if plot[4]==site:bounds=plot[1]+Vector2.ONE*2.4;break
	assert(bounds.x>0.)
	# The surveyed rectangle is in world space. The fishing village is
	# oblique. Include its four far corners, not just the street ends.
	var extent=(bounds*absf(axis.x)+Vector2(bounds.y,bounds.x)*absf(axis.y)).ceil()+Vector2.ONE
	area=Rect2(-extent,extent*2.)
	pitch=int(area.size.x*SCALE)
	canvas=Image.create_empty(pitch,int(area.size.y*SCALE),false,Image.FORMAT_R8)
	fill(area,WILD)
	side=v.outside
	var city=Passage.FILES.has(site)
	fill(side,VERGE)
	# Short near crossings, an uncut margin behind fences and long grass on
	# the outer verge. Never draw over a path from a later loop.
	for r in v.lanes:fill(r.grow(7.4),MOWN)
	for r in v.footprints:fill(r.grow(4.142),MOWN)
	for r in v.verge:fill(r.grow(1.7),VERGE)
	if city:
		var wear=Image.load_from_file(Passage.asset(site))
		wear.shrink_x2()
		wear.resize(int(side.size.x),int(side.size.y),Image.INTERPOLATE_BILINEAR)
		wear.convert(Image.FORMAT_RG8)
		worn=wear.get_data()
		for r in v.paths+v.laybys:fill(r.grow(.57))
		if site==21:
			for r in West.hard:fill(r.grow(.532))
			for r in West.poles:fill(Rect2(r[0],Vector2.ZERO).grow(.623))
			# Clock gardens and the gravel of the existing fuel queues.
			fill(Rect2(-190.,-13.,56.,41.))
			fill(Rect2(171.,-32.,56.,46.))
		else:
			# The old housing estate has a bespoke lawn mask. Keep it and
			# its service lanes separate, including the emergency forecourt.
			fill(Flats.YARD.grow(.67))
			fill(Rect2(-239.,-24.,682.,48.))
	else:
		var w=215. if v.town else 113.
		var depth=10.29 if v.town else 8.187
		fill(Rect2(-w,-depth,2.*w,depth*2.))
		for plot in v.apron_paint:
			var size=Vector2(plot.z,plot.w)
			if size.x>0.:fill(Rect2(Vector2(plot.x,plot.y)-size,size*2.).grow(.88))
		for lot in v.lots:
			var width=lot.dim.x*.415 if lot.open else 1.42 if lot.type=="flat" else lot.dim.x*.395 if lot.type in ["work","shed"] else .64
			var span=Vector2(width,4.54)
			if lot.q%2:span=Vector2(span.y,span.x)
			fill(Rect2(lot.entry+lot.front*4.086-span,span*2.).grow(.526))
			if lot.type in ["flat","work","workshop","quarry","hardware"]:fill(lot.rect.grow(2.944))
			if lot.type in ["cottage","hip","shed"] and lot.seed%5<3:
				var mid=lot.at-lot.front*(lot.dim.y*.5+2.71)
				var half=Vector2(2.77,1.575) if lot.q%2==0 else Vector2(1.575,2.77)
				fill(Rect2(mid-half,half*2.).grow(.471))
	for r in v.lanes:fill(r.grow(3.376 if site==21 else 2.345 if site==20 else 2.072))
	for r in v.footprints+v.front:fill(r.grow(1.48 if not city else .93))
	for r in v.restricted+v.yard_boxes+v.stops+v.parking:fill(r.grow(.783))
	for r in v.verge:fill(r.grow(.247))
	for trunk in v.trees:fill(Rect2(trunk,Vector2.ZERO).grow(.331))
	if site==21:
		for tree in West.trees:fill(Rect2(tree[0],Vector2.ZERO).grow(.425))
	# Do not put vegetation into another district's station or fuel yard.
	for plot in Land.plots[Land.cell_at(center.x,center.y)]:
		if plot[4]==site:continue
		var offset=plot[0]-center
		var reach=plot[1]*absf(axis.x)+Vector2(plot[1].y,plot[1].x)*absf(axis.y)
		fill(Rect2(local(offset)-reach,reach*2.).grow(4.))
	cuts=canvas.get_data()
	canvas=null

func local(delta:Vector2)->Vector2:
	return Vector2(delta.x*axis.x-delta.y*axis.y,delta.y*axis.x+delta.x*axis.y)

func cut(world:Vector2)->int:
	var delta=world-center
	if absf(delta.x)>=bounds.x or absf(delta.y)>=bounds.y:return 0
	var at=local(delta)
	var pixel=(at-area.position)*SCALE
	var code=cuts[int(pixel.y)*pitch+int(pixel.x)]
	if not code:return 0
	if not worn.is_empty() and side.has_point(at):
		var p=at-side.position
		var i=(int(p.y)*int(side.size.x)+int(p.x))*2
		if worn[i]>14 or worn[i+1]>29:return 0
	if site==20 and Land.PORT.clear(world.x,world.y):return 0
	if Land.RAIL.reserve(world):return 0
	var distance=Land.road_sample(world).x
	if distance<(7.764 if site==21 else 6.418):return 0
	if distance<9.5 and code==WILD:return MOWN
	return code

func meets(origin:Vector2,width:float)->bool:
	return Rect2(center-bounds,bounds*2.).intersects(Rect2(origin,Vector2.ONE*width))
