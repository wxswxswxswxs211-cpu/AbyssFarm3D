extends SceneTree
# Rebuild after changing lanes, parking, height samples, station bounds
# or any footprint. Use -- --verify to compare without writing.
const Streets=preload("res://borough_stream.gd")
const Belt=preload("res://windbreak.gd")
const Land=Belt.Land
const Grove=Belt.Grove
const Beds=Belt.Beds
const Grid=preload("res://city_verge.gd")
var chart
var v
var seeds=RandomNumberGenerator.new()
var cover=FastNoiseLite.new()
var roots
var stems
var placements:PackedFloat32Array
var ground:Image
var extent:Rect2
var count

func shade(point:Vector2,r:float,strength:float):
	var q=point-extent.position-Vector2(.5,.5)
	var a=Vector2i((q-Vector2.ONE*r).floor()).max(Vector2i.ONE)
	var b=Vector2i((q+Vector2.ONE*r).ceil()).min(ground.get_size()-Vector2i.ONE)
	for j in range(a.y,b.y):
		for i in range(a.x,b.x):
			var d=Vector2(i,j).distance_to(q)
			if d>r:continue
			var intensity=(1.-smoothstep(.11*r,r,d))*strength
			if ground.get_pixel(i,j).r<intensity:ground.set_pixel(i,j,Color(intensity,0.,0.))

func row(p:Vector2,level:float,size:float,kind:int):
	placements.append_array(PackedFloat32Array([p.x,level,p.y,size,seeds.randf_range(-PI,PI),kind]))
	count[kind]+=1
	var radius=size*(1.17 if kind==Grove.Kind.SCRUB else .41)
	shade(p,radius,.711 if kind==Grove.Kind.SCRUB else .941)
	shade(p+Vector2(.36,-.24)*radius,radius*.99,.437)

func bush(p:Vector2,h:float):
	var cut=chart.cut(p)
	if not cut:return
	if cut==Beds.MOWN:h*=.46
	if not stems.clear_rect(Rect2(p,Vector2.ZERO).grow(.247*h)):return
	var near=.43*h
	for d in [Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]:
		if not chart.cut(p+d*near):return
	var pos=v.spot(chart.local(p-v.center))
	if pos.y<Land.SEA+.61:return
	stems.put(Rect2(p,Vector2.ZERO).grow(h*.342))
	row(p,pos.y,h,Grove.Kind.SCRUB)

func woody(p:Vector2,conifer:float):
	var zone=chart.bounds-(p-v.center).abs()
	# Inside the historical clearing, away from the first natural trunks.
	if minf(zone.x,zone.y)<6.146 or chart.cut(p)!=Beds.WILD:return
	var local=chart.local(p-v.center)
	if v.outside.grow(5.551).has_point(local):return
	if Land.road_sample(p).x<12.6 or Land.RAIL.locate(p).x<10.74:return
	if not roots.clear_rect(Rect2(p,Vector2.ZERO).grow(2.375)):return
	for d in [Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]:
		if chart.cut(p+d*4.)!=Beds.WILD:return
	var pos=v.spot(local)
	if pos.y<Land.SEA+1.:return
	var pine=seeds.randf()<conifer
	var height=seeds.randf_range(8.8,16.2) if pine else seeds.randf_range(6.1,13.9)
	row(p,pos.y,height,Grove.Kind.SPRUCE if pine else Grove.Kind.BIRCH)
	roots.put(Rect2(p,Vector2.ZERO).grow(2.263))
	stems.put(Rect2(p,Vector2.ZERO).grow(.51))
	for j in seeds.randi_range(1,4):
		bush(p+Vector2.from_angle(2.4*j+seeds.randf())*seeds.randf_range(1.811,5.224),seeds.randf_range(.767,2.136))

func seed_bank(p:Vector2,axis:Vector2,r:int,height:float):
	for k in r:
		var t=seeds.randf_range(-1.,1.)
		var q=p+axis*t*r*.927+axis.orthogonal()*seeds.randf_range(-1.84,1.92)
		bush(q,height*seeds.randf_range(.512,1.063)*(1.-.33*absf(t)))

func wild_center():
	var f=Vector2(seeds.randf(),seeds.randf())
	return v.center+chart.bounds*(f*2.-Vector2.ONE)

func plant(n):
	v=Streets.plan_for(n)
	chart=Beds.new()
	chart.survey(v)
	extent=Rect2(v.center-chart.bounds,chart.bounds*2.).grow(6.6)
	extent=Rect2(extent.position.round(),extent.size.round())
	ground=Image.create_empty(int(extent.size.x),int(extent.size.y),false,Image.FORMAT_R8)
	roots=Grid.new()
	stems=Grid.new()
	seeds.seed=223811+n*4527
	placements=PackedFloat32Array()
	count=[0,0,0,0]
	for t in v.trees:
		stems.put(Rect2(v.global(t),Vector2.ZERO).grow(.611))
	if n==21:
		for t in Streets.West.trees:stems.put(Rect2(v.global(t[0]),Vector2.ZERO).grow(.783))
	var fir=.618 if n in [24,26,29] else .218 if n in [20,27,30] else .374
	# Broken runs along the railway. Leave gaps to see the far fields
	# from the waiting area, and low cover on the track side of the walk.
	if n==21:
		for col in range(-348,353,8):
			var x=col+seeds.randf_range(-3.,3.)
			if sin(.063*x)+.528*cos(.111*x)>-.726:
				seed_bank(v.center+Vector2(x,190.+2.13*sin(x*.091)),Vector2.RIGHT,9,2.015)
			for k in 3:
				var z=228.+sin(.049*x)*5.+seeds.randf_range(-4.,4.)+k*7.3
				if cos(.068*x)+.61*sin(.157*x)>-.67 or seeds.randf()<.123:
					woody(v.center+Vector2(x+seeds.randf_range(-4.,4.),z),fir-.178)
	# Pioneer patches across the gaps between naturally seeded woodland
	# and the outer lots. Group by exposure, leaving a variety of meadows.
	for i in ceili(extent.get_area()/554.):
		var seed_site=wild_center()
		if chart.cut(seed_site)!=Beds.WILD:continue
		var score=cover.get_noise_2dv(seed_site)
		if score<-.144 and seeds.randf()<.817:continue
		var ratio=clampf(fir+cover.get_noise_2dv(seed_site*.337),.081,.879)
		var spin=seeds.randf()*TAU
		for k in seeds.randi_range(4,12):
			var reach=sqrt(float(k))*seeds.randf_range(3.83,7.161)
			woody(seed_site+Vector2.from_angle(spin+k*2.4)*reach,ratio)
	# Lower growth in lanes and on the sheltered side of backyard fences.
	for r in v.verge:
		if seeds.randf()>.451:continue
		var axis=Vector2.RIGHT if r.size.x>r.size.y else Vector2.DOWN
		seed_bank(v.global(r.get_center()),axis.rotated(v.angle),clampi(int(r.size.length()*.74),3,10),1.32)
	for i in ceili(extent.get_area()/794.):
		var p=wild_center()
		var code=chart.cut(p)
		if not code or code==Beds.MOWN:continue
		var yaw=cover.get_noise_2dv(p)*3.42
		seed_bank(p,Vector2.from_angle(yaw),seeds.randi_range(4,10),1.612 if code==Beds.VERGE else 2.19)
	print("EDGE ",n," spruce ",count[0]," birch ",count[1]," bush ",count[3]," metres ",ground.get_size())
	return [chart.snapshot(),placements,ground.get_data()]

func _initialize():
	cover.seed=691228
	cover.frequency=.0138
	cover.fractal_octaves=2
	var payload={}
	for n in Streets.Blocks.IDS+Streets.Plan.DISTRICTS:payload[n]=plant(n)
	if OS.get_cmdline_user_args().has("--verify"):
		for n in payload:
			if payload[n]!=Belt.chart(n):
				push_error("Rebuild margin "+str(n));quit(1);return
	else:
		var f=FileAccess.open_compressed(Belt.STORE,FileAccess.WRITE,FileAccess.COMPRESSION_ZSTD)
		if not f:quit(2);return
		f.store_var(payload,false)
		f.close()
	quit()
