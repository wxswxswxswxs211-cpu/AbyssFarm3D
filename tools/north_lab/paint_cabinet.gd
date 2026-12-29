extends SceneTree
# Two linear 2K stock sheets. The same surface scale is used at the rack,
# in the player's hands, on the sling and with a moving bolt.
const SIZE=2048
const PERIOD=float(SIZE)

func paper(seed_:int,freq:float,depth:int)->FastNoiseLite:
	var r=FastNoiseLite.new()
	r.seed=seed_
	r.frequency=freq
	r.fractal_octaves=depth
	return r

func scratch(mask:Image,rng:RandomNumberGenerator,at:Vector2,angle:float,length_:int,width:float,value:float):
	var axis=Vector2.from_angle(angle)
	var side=axis.orthogonal()
	var delta=rng.randfn(.0,.29)
	var p=at
	for j in length_:
		var t=float(j)/length_
		var coverage=value*smoothstep(.0,.18,minf(t,1.-t))*rng.randf_range(.41,1.)
		var centre=p+side*(delta*sin(t*PI)+rng.randfn(.0,.086))
		for offset in range(-2,3):
			var v=centre+side*float(offset)
			var x=posmod(roundi(v.x),SIZE)
			var y=posmod(roundi(v.y),SIZE)
			var d=absf(side.dot(Vector2(roundf(v.x),roundf(v.y))-centre))
			if d<width+.64:
				var amount=coverage*clampf(width+.64-d,0.,1.)
				if amount>mask.get_pixel(x,y).r:mask.set_pixel(x,y,Color(amount,.0,.0))
		p+=axis

func _initialize():
	var n0=paper(227,.00176,4)
	var n1=paper(802,.0086,4)
	var n2=paper(587,.043,3)
	var n3=paper(417,.161,3)
	var n4=paper(633,.33,2)
	var rng=RandomNumberGenerator.new()
	rng.seed=2711329
	var mask=Image.create_empty(SIZE,SIZE,false,Image.FORMAT_R8)
	for i in 2755:
		var origin=Vector2(rng.randf_range(.0,PERIOD),rng.randf_range(.0,PERIOD))
		var direction=rng.randfn(.0,.174) if i%3 else rng.randf_range(-PI,PI)
		var length_=rng.randi_range(7,79) if i%7 else rng.randi_range(69,304)
		var strength=rng.randf_range(.14,.9)
		var w=rng.randf_range(.09,.74)
		for j in (rng.randi_range(2,6) if i%10==0 else 1):
			scratch(mask,rng,origin+Vector2(.0,rng.randfn(.0,4.3)),direction+rng.randfn(.0,.019),length_,w,strength)
	var sheet=Image.create_empty(SIZE,SIZE,false,Image.FORMAT_RGBA8)
	var relief=Image.create_empty(SIZE,SIZE,false,Image.FORMAT_RGBA8)
	var height=PackedFloat32Array()
	height.resize(SIZE*SIZE)
	for j in SIZE:
		var y=float(j)
		for i in SIZE:
			var x=float(i)
			var border=smoothstep(.0,84.,minf(minf(x,y),minf(PERIOD-y-1.,PERIOD-x-1.)))
			var wave=n0.get_noise_2d(x*.75,y*1.31)
			var bow=n1.get_noise_2d(x*.28,y*.97)
			var cut=n2.get_noise_2d(x,y)
			var dust=n3.get_noise_2d(x,y)
			var sand=n4.get_noise_2d(x,y)
			var oil=n1.get_noise_2d(x+1119.,y)
			var z=y+wave*88.+bow*21.+cut*1.1
			var ribbon=sin(z*.119+3.6*n0.get_noise_2d(x,y*1.7)+cos(z*.035))
			var pore=n3.get_noise_2d(x*.087,z)
			var grain=ribbon*.149+(.42+bow*.21)*pore+.16*n4.get_noise_2d(x*.056,z)+.37*bow+.19*wave-.23*pow(maxf(.0,ribbon),6.)
			var turning=n3.get_noise_2d(x*.037,y*1.48)*.28+n4.get_noise_2d(x*.021,y*2.632)*.176
			var stain=wave*.284+oil*.334+cut*.131+dust*.064
			var scars=mask.get_pixel(i,j).r
			var grain_fade=clampf(border+.13,.0,1.)
			sheet.set_pixel(i,j,Color(.51+grain*grain_fade,.51+turning*grain_fade+.101*sand,.5+stain*border,scars).clamp())
			height[j*SIZE+i]=turning*.28*grain_fade+.14*sand+.068*dust+.076*stain*border-scars*.38
	for j in SIZE:
		for i in SIZE:
			var d=height[j*SIZE+posmod(i+1,SIZE)]-height[j*SIZE+posmod(i-1,SIZE)]
			var e=height[posmod(j+1,SIZE)*SIZE+i]-height[posmod(j-1,SIZE)*SIZE+i]
			var v=sheet.get_pixel(i,j)
			var u=height[j*SIZE+i]
			var rough=.54+u*.36+(v.b-.5)*.67+(v.g-.5)*.22+v.a*.21
			relief.set_pixel(i,j,Color(.5-d*.7,.5-e*.7,rough,.5+u*.83).clamp())
	var ok=sheet.save_png("res://finishes/armature_oil.png")==OK and relief.save_png("res://finishes/armature_lap.png")==OK
	if ok:print("PASS  two linear workshop sheets ",SIZE)
	print("RESULT 1 checks, ",0 if ok else 1," failures")
	quit(0 if ok else 1)
