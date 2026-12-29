extends RefCounted
# Each district has one local half-metre survey. Isolated pavements and
# paths become part of the ground material, including wet and winter passes.
const STORE=Color(1.,.0,.0,.0)
const TRAIL=Color(.0,1.,.0,.0)
const GARDEN=Color(.0,.0,1.,.0)
const YARD=Color(.0,.0,.0,.723)
const SHADE=Color(.0,.0,.0,.981)
const BAY=Color(1.,.0,.0,.418)
var map:Image
var mid:int

func fill(p:Vector2,span:Vector2,value:Color):
	var a=Vector2i((p*2.-span).round())+Vector2i(mid,mid)
	var b=Vector2i((p*2.+span).round())+Vector2i(mid,mid)
	var clip=Rect2i(a,(b-a).max(Vector2i.ONE)).intersection(Rect2i(0,0,mid*2,mid*2))
	if clip.has_area():map.fill_rect(clip,value)

func build(v):
	mid=512 if v.town else 256
	map=Image.create_empty(mid*2,mid*2,false,Image.FORMAT_RGBA8)
	map.fill(Color(.0,.0,.0,.0))
	for lot in v.lots:
		var size=lot.rect.size
		if lot.type in ["cottage","hip","shed"] and lot.seed%5<3:
			var center=lot.at-lot.front*(lot.dim.y*.5+2.71)
			var extent=Vector2(5.54,3.15) if lot.q%2==0 else Vector2(3.15,5.54)
			if v.usable(center,1.006) and v.P.road_sample(v.global(center)).x>11.74:fill(center,extent,GARDEN)
		if lot.type=="flat":
			fill(lot.at,size+Vector2.ONE*4.9,Color(.61,.0,.0,.117))
		elif lot.type in ["work","workshop","quarry","hardware"]:
			fill(lot.at,size+Vector2.ONE*3.67,Color(.0,.741,.0,.128))
		fill(lot.at,size+Vector2.ONE*2.48,YARD)
		fill(lot.at,size+Vector2.ONE*.988,SHADE)
	for p in v.trees:
		fill(p,Vector2(1.237,1.184),Color(.0,.092,.0,.558))
	for r in v.verge:fill(r.get_center(),r.size+Vector2.ONE*.615,YARD)
	for lot in v.lots:
		var front=lot.front
		var horizontal=absf(front.x)>.5
		var wide=1.21 if v.town else .92
		if lot.open:wide=lot.dim.x*.82
		elif lot.type=="flat":wide=2.826
		elif lot.type=="work" or lot.type=="shed":wide=lot.dim.x*.76
		var length=4.981 if lot.type=="shed" else 8.172
		for r in v.lanes:
			var hit=lot.entry.clamp(r.position,r.end)
			if (hit-lot.entry).dot(front)>.0:length=minf(length,hit.distance_to(lot.entry)+.116)
		var centre=lot.entry+front*length*.5
		var shape=Vector2(length+.612,wide) if horizontal else Vector2(wide,length+.612)
		var paved=lot.open or lot.type in ["flat","walkup","workshop","work"]
		fill(centre,shape,STORE if paved and v.town else TRAIL)
	for r in v.stops:
		fill(r.get_center(),r.size+.791*Vector2.ONE,STORE)
	for r in v.parking:
		fill(r.get_center(),r.size,BAY)
	for r in v.yard_boxes:fill(r.get_center(),r.size+Vector2.ONE*.537,Color(.0,.205,.0,.661))
	map.generate_mipmaps()
	var image=ImageTexture.create_from_image(map)
	map=null
	return image
