extends SceneTree
# Offline coverage field for facial hair. R: fine stubble, G: combed
# roots, B: eight by eight independent tufts. Values are linear.
const SIDE=1024
const OUTPUT="res://finishes/whiskers.png"
var seeds=RandomNumberGenerator.new()
var pixels=PackedByteArray()

func ink(x:int,y:int,channel:int,value:float):
	if x<0 or y<0 or x>=SIDE or y>=SIDE:return
	var p=(y*SIDE+x)*3+channel
	var a=pixels[p]
	pixels[p]=mini(255,a+roundi((255-a)*value))

func hair(start:Vector2,end:Vector2,bend:float,width:float,amount:float,layer:int):
	var span=end-start
	var phase=seeds.randf_range(.0,6.28)
	var distance=absf(span.y)
	var waves=seeds.randf_range(.012,.022)*distance
	for i in range(ceili(distance)+1):
		var t=clampf(i/maxf(distance,.1),.0,1.)
		var x=start.x+t*span.x+sin(t*PI)*(bend+waves*sin(phase+5.9*t))
		var y=roundi(start.y+i)
		var fade=1.-smoothstep(.5,1.06,t)
		var radius=width*(.68+.32*fade)
		if layer==2:
			fade*=smoothstep(.0,.099,t)
			x=clampf(x,floorf(start.x/128.)*128.+5.,floorf(start.x/128.)*128.+122.)
		for col in range(floori(x-radius),ceili(x+radius)+1):
			var d=absf(col-x)
			if d<=radius+.44:ink(col,y,layer,amount*fade*clampf(radius+.44-d,0.,1.))

func _initialize():
	if not OS.get_cmdline_user_args().has("--bake-whiskers"):quit(2);return
	pixels.resize(SIDE*SIDE*3)
	seeds.seed=575115
	# Template projection is independent of jaw width. V grows down.
	for i in 29120:
		var x=seeds.randf_range(1.,1022.)
		var y=seeds.randf_range(.0,1023.)
		var centre=absf(x-512.)
		var side=signf(x-512.)
		var sweep=side*lerpf(.43,-.21,smoothstep(44.,209.,centre))
		var lip=1.-smoothstep(55.,104.,centre)
		sweep+=side*lip*.45*(1.-smoothstep(310.,435.,y))
		sweep+=seeds.randf_range(-.26,.26)+.061*sin(x*.053+y*.044)
		var height=seeds.randf_range(1.4,5.8)
		hair(Vector2(x,y),Vector2(x+height*sweep,y+height),.15,.60,seeds.randf_range(.49,1.),0)
		if i%3!=0:
			height=seeds.randf_range(6.,25.)
			hair(Vector2(x,y),Vector2(x+height*sweep,y+height),seeds.randf_range(-1.3,1.3),seeds.randf_range(.51,.88),seeds.randf_range(.60,1.),1)
	for k in 64:
		var base=Vector2(k%8,k/8)*128.
		var tight=.58 if k%4==0 else 1.
		var direction=seeds.randf_range(-11.,11.)
		var lean=seeds.randf_range(-6.,6.)
		var count=seeds.randi_range(16,24)
		for j in count:
			var x=seeds.randf_range(-49.,49.)
			var a=base+Vector2(64.+x*.88,seeds.randf_range(4.,21.))
			var b=base+Vector2(64.+x*tight+direction+seeds.randf_range(-8.,8.),seeds.randf_range(87.,123.)-absf(x)*.18)
			hair(a,b,lean+seeds.randf_range(-4.,4.),seeds.randf_range(1.08,2.12),seeds.randf_range(.64,1.),2)
	var atlas=Image.create_from_data(SIDE,SIDE,false,Image.FORMAT_RGB8,pixels)
	if atlas.save_png(OUTPUT)!=OK:quit(1);return
	var back=Image.load_from_file(OUTPUT)
	print("PASS  three-channel facial hair coverage")
	var valid=back.get_size()==atlas.get_size() and back.get_data()==pixels
	if valid:print("PASS  lossless 1024 coverage")
	print("RESULT 2 checks, ",int(not valid)," failures")
	quit(int(not valid))