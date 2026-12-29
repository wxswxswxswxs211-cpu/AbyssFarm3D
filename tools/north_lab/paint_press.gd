extends SceneTree
# Model-space road grime masks and instrument artwork. No source imagery.
const BLACK=Color("15191b")
const IVORY=Color("eee6d2")
const RED=Color("d05d48")
const GREY=Color("848d8f")
var atlas=Image.create(2048,2048,false,Image.FORMAT_RGBA8)
var glyphs={
"0":"6999996","1":"2622227","2":"691248f","3":"e11611e","4":"1399f11","5":"f88e11e","6":"688e996","7":"f112244","8":"6996996","9":"6997116",
"A":"699f999","B":"e99e99e","C":"7888887","D":"e99999e","E":"f88e88f","F":"f88e888","H":"999f999","K":"99ace99","M":"9fff999","N":"9ddbb99",
"P":"e99e888","R":"e99ea99","S":"788611e","T":"f222222","V":"9999966","X":"9966699","Y":"9962222","Z":"f11248f","-":"000f000"," ":"0000000","/":"1122244"}
func box(p,x,y,c):
	atlas.fill_rect(Rect2i(Vector2i(p)-Vector2i(x,y)/2,Vector2i(x,y)),c)
func lettering(center,t,dx,dy,col):
	var n=t.length()
	var origin=center-Vector2((n*5-1)*dx*.5,dy*3.5)
	for k in n:
		var rows=glyphs[t[k]]
		for y in 7:
			var v=String(rows[y]).hex_to_int()
			for x in 4:
				if (v & (8>>x))!=0:
					atlas.fill_rect(Rect2i(Vector2i(origin)+Vector2i((5*k+x)*dx,y*dy),Vector2i(dx+1,dy)),col)
func line(a,b,w,c):
	var steps=ceili(a.distance_to(b)*1.3)
	for k in steps+1:box(a.lerp(b,float(k)/maxi(steps,1)),w,w,c)
func dial(n:int):
	var p=Vector2(256+(n%2)*512,1280+int(n/2)*512)
	for i in 512:
		for j in 512:
			var r=Vector2(i-256,j-256).length()
			var col=Color("1d2325").lerp(Color("08090a"),smoothstep(172.,270.,r))
			if r<246. and r>244.:col=GREY
			if r<211. and r>208.:col=Color("4b5050")
			if r<196. and r>194.:col=Color("303536")
			atlas.set_pixel(int(p.x)-256+i,int(p.y)-256+j,col)
	var tick=[12,8,4,4][n]
	var sub=[5,5,2,2][n]
	for i in tick*sub+1:
		var f=float(i)/(tick*sub)
		var turn=lerpf(-2.3,2.3,f) if n<2 else lerpf(-1.54,1.54,f)
		var u=Vector2.UP.rotated(turn)
		var major=i%sub==0
		var col=IVORY
		if (n==1 and f>.755) or (n==2 and f<.15) or (n==3 and f>.82):col=RED
		line(p+u*(189. if major else 212.),p+u*234.,6 if major else 3,col)
		if major:
			if n<=1:
				lettering(p+u*152.,str(int(i/sub)*(20 if not n else 1)),3 if n==0 else 5,5 if n==0 else 6,col)
			elif i==0 or i==tick*sub:lettering(p+u*145.,("E" if not i else "F") if n==2 else ("C" if not i else "H"),6,7,col)
	lettering(p+Vector2(0,79),["KM/H","X1000","1/2","C"][n],4 if n<2 else 6,4 if n<2 else 6,IVORY)
	if n<=1:
		line(p-Vector2(54,73),p+Vector2(54,-73),2,GREY)
		lettering(p+Vector2(0,-46),"SEVER",3,3,IVORY)
		if n==0:
			box(p+Vector2(0,150),154,44,Color("080808"))
			lettering(p+Vector2(0,150),"167241",4,4,IVORY)
		else:lettering(p+Vector2(0,120),"RPM",3,3,RED)
func tread():
	var field=PackedFloat32Array();field.resize(512*1024)
	for i in 512:
		var u=absf(i-255.5)
		for j in 1024:
			var v=j+int(i<256)*13
			var rib=fposmod(v+u*.19+maxf(0.,u-122.)*.256,32.)
			var h=1.
			if (u>48. and u<65.) or (u>132. and u<149.):h=.11
			if minf(rib,32.-rib)<(3. if u<130. else 5.3) and u>12.:h=.19
			if absf(rib-16.)<1.5 and u>42.:h=.48
			if absf(u-89.)<1.7 or u<3.:h=.32
			field[i+512*j]=h
	for i in 512:
		for j in 1024:
			var k=i+512*j
			var d=field[k]
			var a=field[k-1] if i else d
			var b=field[k+1] if i<511 else d
			var c=field[k-512] if j else d
			var e=field[k+512] if j<1023 else d
			atlas.set_pixel(1024+i,1024+j,Color(.5+.49*(a-b),.5+.49*(c-e),d,1.))
func plates():
	var labels=["K 142 BT","T 736 HK","X 687 RH","P 814 TM","A 472 EP","M 892 CV","B 279 AA","E 651 KC"]
	for i in 8:
		var p=Vector2(1792,1088+128*i)
		box(p,512,128,BLACK)
		box(p,500,113,Color("d9d9ce"))
		box(p-Vector2(227,0),39,111,Color("30415c"))
		lettering(p-Vector2(227,0),"N",5,6,IVORY)
		lettering(p-Vector2(37,0),labels[i],9,12,BLACK)
		box(p+Vector2(157,0),4,112,BLACK)
		lettering(p+Vector2(201,-15),str(28+i*3),7,8,BLACK)
		lettering(p+Vector2(201,29),"SV",5,3,BLACK)
func patina():
	var a=FastNoiseLite.new()
	a.seed=47011;a.frequency=.006;a.fractal_octaves=5
	var b=FastNoiseLite.new()
	b.seed=9927;b.frequency=.058;b.fractal_octaves=3
	for y in 1024:
		for x in 2048:
			var u=float(x)
			var v=float(y)
			var soil=a.get_noise_2d(u,v)
			var dust=b.get_noise_2d(u,v)
			var drip=b.get_noise_2d(u*.61,v*.082)+.311*b.get_noise_2d(u*2.6,v*.152)
			var worn=smoothstep(.34,.82,dust*.776+soil*.754)
			var rust=smoothstep(.47,.71,dust*.96+soil*.4+.166*drip)
			atlas.set_pixel(x,y,Color(clampf(.5+soil*.581+.197*dust,0.,1.),.5+.452*drip,worn,rust))
	var rand=RandomNumberGenerator.new()
	rand.seed=42095
	for i in 192:
		var p=Vector2(rand.randf_range(44.,1961.),rand.randf_range(30.,978.))
		var dir=Vector2.RIGHT.rotated(rand.randf_range(-.44,.44))
		var n=rand.randi_range(5,63)
		for j in n:
			p+=dir+Vector2(.0,rand.randf_range(-.27,.27))
			var col=atlas.get_pixelv(Vector2i(p))
			col.a=maxf(col.a,rand.randf_range(.21,.86)*sin(PI*j/n))
			atlas.set_pixelv(Vector2i(p),col)
func _initialize():
	for i in 4:dial(i)
	tread()
	plates()
	patina()
	var rc=atlas.save_png("res://finishes/motor_sheet.png")
	quit(rc)
