extends SceneTree
# Fixed print in millimetres of cranial bind space. Each of the four
# portraits has its own large sun marks, small satellites and clear zones.
const SPAN=Vector2i(1024,768)
const SCALE=6.4
const SEEDS=[53317,147211,117991,602084]
var screen=Image.create_empty(SPAN.x*2,SPAN.y*2,false,Image.FORMAT_L8)
var rng=RandomNumberGenerator.new()
var base=Vector2i.ZERO
var centres=[]
var total=0

func stamp(p:Vector2,radius:float,value:float):
	var turn=rng.randf_range(-PI,PI)
	var ext=Vector2(radius,radius*rng.randf_range(.55,.97))*SCALE
	var at=Vector2(base)+Vector2(p.x+80.,63.-p.y)*SCALE
	var wobble=rng.randf_range(-2.,3.)
	var size=ceili(ext.x*1.6+1.)
	var origin=Vector2i(at)
	var softness=clampf(.133+.64/ext.y,.149,.58)
	for y in range(origin.y-size,origin.y+size+1):
		for x in range(origin.x-size,origin.x+size+1):
			var q=(Vector2(x+.5,y+.5)-at).rotated(turn)/ext
			var rr=q.length()
			if rr>1.6:continue
			var a=q.angle()
			var rim=.957+.118*sin(3.*a+wobble)+.074*sin(5.*a-turn)+.042*sin(9.*a-wobble)
			var amount=(1.-smoothstep(rim-softness,rim+softness,rr))*(1.03-rr*.26)
			if amount<=.0005:continue
			var old=screen.get_pixel(x,y).r
			var shade=minf(.989,old+(1.-old)*amount*value)
			screen.set_pixel(x,y,Color(shade,shade,shade))
	total+=1

func safe(p:Vector2,radius:float):
	var px=absf(p.x)
	if px>69. or p.y< -53. or p.y>47.:return false
	if ((Vector2(px,p.y)-Vector2(31.,1.))/Vector2(22.,12.)).length()<1.:return false
	if p.y< -26. and px<17.:return false
	for seen in centres:
		if p.distance_squared_to(Vector2(seen.x,seen.y))<pow((radius+seen.z)*.94,2.):return false
	return true

func cheek(id:int):
	var count=[97,145,77,122][id]
	for j in count:
		var weight=rng.randf()
		var r=.31+pow(rng.randf(),1.61)*1.17
		for attempt in 17:
			var x=rng.randfn(37.,12.6)
			var y=rng.randfn(-22.7+(x-37.)*.172,7.95)
			if weight<.19:
				x=absf(rng.randfn(2.,8.1))
				y=rng.randfn(-15.,5.7)
				r*=.97
			elif weight>.934:y=rng.randfn(32.5,6.)
			var side=1. if rng.randf()<[.407,.616,.556,.435][id] else -1.
			var spot=Vector2(x*side,y)
			if not safe(spot,r):continue
			centres.append(Vector3(spot.x,spot.y,r))
			stamp(spot,r,rng.randf_range(.247,.875))
			for k in rng.randi_range(0,3):
				var at=spot+Vector2.from_angle(rng.randf_range(-PI,PI))*rng.randf_range(1.49,5.47)
				var tiny=rng.randf_range(.2,.53)
				if safe(at,tiny):stamp(at,tiny,rng.randf_range(.155,.621))
			break
	# A small number of stable individual marks on the cheek and temple.
	var dots=[[Vector2(48.,-43.),Vector2(-23.,-25.)],[Vector2(-49.,-29.),Vector2(30.,-17.)],[Vector2(-41.,-32.),Vector2(-53.,-9.)],[Vector2(44.,-15.),Vector2(-35.,-31.)]][id]
	for p in dots:stamp(p,1.089,.948)

func _initialize():
	for id in 4:
		base=Vector2i(id%2*SPAN.x,int(id/2)*SPAN.y)
		rng.seed=SEEDS[id]
		total=0
		centres=[]
		cheek(id)
		print("SUN ",id," primary ",centres.size()," stamps ",total)
	var file=OS.get_environment("NORTH_SPOT_BAKE")
	if not file.is_absolute_path():quit(2);return
	quit(screen.save_png(file))
