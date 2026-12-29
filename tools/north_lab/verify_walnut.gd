extends SceneTree
# Offline repeatable material field in linear channels. R: sawn grain,
# G: machined satin, B: broad patina, A: fine abrasion and diagonal wear.
const N=768

func field(s,f,passes=3):
	var m=FastNoiseLite.new()
	m.seed=s
	m.frequency=f
	m.fractal_octaves=passes
	return m

func _initialize():
	var dir=OS.get_environment("NORTH_QA_PROOF")
	if dir.is_empty():quit(2);return
	var warp=field(9137,.0065)
	var cloudy=field(3110,.018)
	var pores=field(1347,.179)
	var cut=field(228,.105,2)
	var flecks=field(99,.32)
	var black=field(171,.049)
	var abrasion=Image.create_empty(N,N,false,Image.FORMAT_RGBA8)
	var rng=RandomNumberGenerator.new()
	rng.seed=294297
	for j in 3300:
		var length_=rng.randf_range(2.,58.) if j%13 else rng.randf_range(31.,179.)
		var u=Vector2(rng.randf_range(0.,N),rng.randf_range(0.,N))
		var a=rng.randfn(-.023,.097) if j%4 else rng.randf_range(-PI,PI)
		var direction=Vector2.from_angle(a)
		var depth=rng.randf_range(.11,.86)
		for k in int(length_):
			var v=u+direction*k
			var coverage=depth*smoothstep(.0,.22,1.-absf(2.*k/length_-1.))*rng.randf_range(.54,1.)
			abrasion.set_pixel(posmod(int(v.x),N),posmod(int(v.y),N),Color(coverage,.0,.0,1.))
	var im=Image.create_empty(N,N,false,Image.FORMAT_RGBA8)
	for y in N:
		for x in N:
			var u=float(x)
			var v=float(y)
			var cloud=cloudy.get_noise_2d(u,v)
			var fibre=warp.get_noise_2d(u*.66,v*1.13)
			var w=v+fibre*31.+cloud*1.45
			var root=sin(w*.28+warp.get_noise_2d(u*.26,v)*10.)
			var hair=pores.get_noise_2d(u*.051,w)
			var grain=.48+.183*fibre+.107*root+.305*hair+.085*pores.get_noise_2d(u*.126,w*2.68)+.14*root*hair
			var brush=cut.get_noise_2d(u*.095,v*3.215)+.45*flecks.get_noise_2d(u,v)
			var rub=cloud*.39+black.get_noise_2d(u,v)*.24+.084*pores.get_noise_2d(u,v)
			var scars=abrasion.get_pixel(x,y).r
			var fall=smoothstep(0.,32.,minf(minf(u,v),minf(N-1.-v,N-1.-u)))
			var strip=smoothstep(.0,14.,minf(v,N-1.-v))
			var color=Color(.5+(grain-.5)*strip,.5+brush*.25,.5+rub*fall,scars)
			im.set_pixel(x,y,color.clamp())
	var done=im.save_png(dir+"/walnut.png")==OK
	if done:print("PASS  walnut and burnishing masks 768x768")
	print("RESULT 1 checks, ",0 if done else 1," failures")
	quit(0 if done else 1)
