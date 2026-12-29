extends RefCounted
# Combine street survey and parking in one local material field. Weather,
# foliage and driving all read the same metre plan. Nothing queries the save.
const Book=preload("res://convoy_catalog.gd")
const Cache=preload("res://city_verge.gd")
const SCALE=3.
const FILES={20:"quay",21:"ridge"}
static var maps={}
var plot:Image
var frame:Rect2
var fence=Cache.new()
var count=0
var junctions=0
var rng=RandomNumberGenerator.new()

static func bays(v):
	var result=[]
	for slot in Book.STOPS:
		if not Book.curb(slot):continue
		var row=Book.STOPS[slot]
		var pt=v.here(row[1])
		if not v.outside.has_point(pt):continue
		var lane=v.lanes[absi(row[4])-1]
		var axis=Vector2.RIGHT if lane.size.x>lane.size.y else Vector2.DOWN
		var normal=Vector2(axis.y,axis.x)*signi(row[4])
		var half=3.64 if Book.layout(slot).category!="bike" else 2.793
		var size=axis*half+normal.abs()*1.552
		result.append({"slot":slot,"center":pt,"axis":axis,"out":normal,"half":half,"rect":Rect2(pt-size,size*2.)})
	return result

static func asset(n):
	return "res://finishes/"+FILES[n]+"_passage.png"

static func bind(mat,v):
	if not maps.has(v.index):
		var channel=Image.load_from_file(asset(v.index))
		assert(channel and channel.get_size()==Vector2i(v.outside.size*SCALE))
		channel.generate_mipmaps()
		maps[v.index]=ImageTexture.create_from_image(channel)
	var rect=v.outside
	var origin=v.center+rect.position
	mat.set_shader_parameter("passage_map",maps[v.index])
	mat.set_shader_parameter("passage_rect",Vector4(origin.x,origin.y,rect.size.x,rect.size.y))

# Soft disks compose by maximum. R: shortcut. G: compacted apron. B: soil
# under a canopy. A: tyre/pavement patches, never surface opacity.
func disk(pt:Vector2,r:float,slot:int,strength:float,feather=.45):
	var pos=(pt-frame.position)*SCALE-Vector2(.5,.5)
	var radius=r*SCALE
	var a=Vector2i((pos-Vector2.ONE*radius).ceil()).max(Vector2i.ONE)
	var b=Vector2i((pos+Vector2.ONE*radius).floor()).min(plot.get_size()-Vector2i(2,2))
	for z in range(a.y,b.y+1):
		for x in range(a.x,b.x+1):
			var d=Vector2(x,z).distance_to(pos)
			if d>=radius:continue
			var t=strength*(1.-smoothstep(feather*radius,radius,d))
			var c=plot.get_pixel(x,z)
			if t>c[slot]:
				c[slot]=t
				plot.set_pixel(x,z,c)

func trail(a,b,scale_:float):
	var length=a.distance_to(b)
	if length<2.8 or length>41.:return false
	var segments=ceili(length*1.95)
	var tangent=(b-a).normalized().orthogonal()
	var control=a.lerp(b,rng.randf_range(.28,.68))+tangent*rng.randf_range(-.091,.091)*length
	var points=[]
	var size=rng.randf_range(.818,1.297)*scale_
	for i in segments+1:
		var t=float(i)/segments
		var pos=a.lerp(control,t).lerp(control.lerp(b,t),t)
		if not fence.clear_rect(Rect2(pos-Vector2.ONE*.401,Vector2.ONE*.802)):return false
		points.append(pos)
	var scuff=rng.randf_range(.61,.97)
	var phase=rng.randf_range(-PI,PI)
	for i in points.size():
		var t=float(i)/segments
		var width=size*(1.+.124*sin(7.*t+phase))
		disk(points[i],width,0,scuff,.117)
		if i%5==0:disk(points[i]+tangent*.489,width*.744,0,scuff*.474,.116)
	return true

func entrance(v,at,forward):
	var roads=[]
	for lane in v.lanes:
		var q=at.clamp(lane.position,lane.end)
		var length=q.distance_to(at)
		if length<4.62 or length>37.:continue
		var delta=at.direction_to(q)
		if forward.dot(delta)<-.109:continue
		roads.append([length-4.4*forward.dot(delta),q])
	roads.sort_custom(func(x,y):return x[0]<y[0])
	for e in roads:
		var tangent=at.direction_to(e[1]).orthogonal()
		for dx in [rng.randf_range(-6.21,6.61),.0,-4.2,4.7]:
			var finish=e[1]+tangent*dx
			if trail(at,finish,1.):count+=1;return

func verge(pt):
	var r=rng.randf_range(1.96,4.37)
	disk(pt,r,2,rng.randf_range(.59,.98),.127)
	disk(pt+Vector2(.77,.414),r*.945,2,.66,.223)

func bay(b):
	var d=Book.layout(b.slot)
	var half=b.half
	# Taper a pull-off into the existing road on both ends.
	for i in range(-ceili(half*2.),ceili(half*2.)+1):
		var x=i*.5
		disk(b.center+b.axis*x,1.836,1,.996,.812)
		if absf(x)>half-.91:disk(b.center+b.axis*(x*1.23)-b.out*.825,1.71,1,.99,.61)
	for side in ([-1.,1.] if d.category!="bike" else [.0]):
		var pos=b.center+b.out*side*d.profile[0]
		for i in range(-9,10):disk(pos+b.axis*i*.266,.446,3,.622,.126)
	disk(b.center+b.axis*1.12,rng.randf_range(.514,1.263),3,.821,.107)

func paint(v,old):
	var west=v.index==21
	rng.seed=31542+v.index
	frame=v.outside
	plot=Image.create(int(frame.size.x*SCALE),int(frame.size.y*SCALE),false,Image.FORMAT_RGBA8)
	plot.fill(Color(0.,0.,0.,0.))
	for box in v.footprints+v.yard_boxes:fence.put(box)
	for t in v.trees:
		fence.put(Rect2(t-Vector2.ONE*.21,Vector2.ONE*.42))
		verge(t)
	for t in old:
		fence.put(Rect2(t-Vector2.ONE*.21,Vector2.ONE*.42))
		verge(t)
	for b in bays(v):
		fence.put(b.rect)
		bay(b)
	var flats=preload("res://port_blocks.gd")
	var blocks=preload("res://west_layout.gd").stack if west else flats.WINGS
	for row in blocks:
		for r in flats.plates(row):fence.put(r)
	if west:
		for p in preload("res://west_layout.gd").PUBLIC:fence.put(p)
	else:
		for i in v.Port.DOORS.size():
			var r=v.Port.floor_plan(i)
			fence.put(Rect2(r.position-v.center,r.size))
	for lot in v.lots:
		if lot.use in ["estate","depot"] or lot.open:continue
		entrance(v,lot.entry+lot.front*1.193,lot.front)
	for row in blocks:
		var broad=row[0]<4
		var a=Vector2(row[1],row[2])
		var yaw=-row[3]*PI*.5
		var p=Vector2(-11.931 if broad else -9.934,3. if broad else .0).rotated(yaw)
		entrance(v,a+p,Vector2.LEFT.rotated(yaw))
	for lane in v.lanes:
		var ew=lane.size.x>lane.size.y
		var axis=Vector2.RIGHT if ew else Vector2.DOWN
		var side=Vector2(axis.y,axis.x)
		var half=maxf(lane.size.x,lane.size.y)*.5
		var width=minf(lane.size.x,lane.size.y)*.5
		for j in ceili(half*.124):
			var offset=axis*rng.randf_range(-half+3.,half-3.)
			var p=lane.get_center()+offset+side*rng.randf_range(-.883,.883)*width
			for i in range(-6,7):
				disk(p+axis*i*.323,rng.randf_range(.34,.84),3,rng.randf_range(.38,.86),.52)
		if not ew:continue
		for other in v.lanes:
			if other.size.x>other.size.y or not lane.intersects(other):continue
			var center=lane.intersection(other).get_center()
			var w=other.size.x*.5
			for x in [-1.,1.]:
				for y in [-1.,1.]:
					if rng.randf()<.557:continue
					var a=center+Vector2(x*(w+.29),y*(width+rng.randf_range(5.,11.)))
					var b=center+Vector2(x*(w+rng.randf_range(6.,12.)),y*(width+.62))
					if trail(a,b,.872):junctions+=1
	return plot
