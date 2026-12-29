extends "res://verify_north_light.gd"
# Repeatable real district photography. Only the output prefix changes for
# the baseline. No mark, character or equipment changes are persisted.
const SurveyPlan=preload("res://coast_plan.gd")
var data={}
var fast=false

func stage(x,z):
	var at=Vector3(x,g.region.ground_at(x,z)+.086,z)
	g.pawn.position=at
	g.kit.previous=at
	g.region.ensure(g)
	g.terrain.tick(g)
	for k in 205:
		g.region.stream_ground(g)
		g.region.herbs.step(g)
		if k>8 and g.region.queue.is_empty() and g.region.herbs.queue.is_empty():break
		await process_frame
	for i in 2:await physics_frame
	return at

func frame(key,at,delta,ray,hour,weather=0,day=10,lens=56.,inside=false):
	var s=g.zone.shift
	s.interior=1. if inside else 0.
	s.wetness=.71 if weather==3 else 0.
	s.snow_depth=.25 if day>=21 else 0.
	time_at(day,hour,weather)
	g.terrain.tick(g)
	await still(key,at,delta,delta+ray,lens)
	var im=root.get_texture().get_image()
	var dist=PackedFloat32Array()
	var hi=0
	var lo=0
	for y in range(6,im.get_height(),7):
		for x in range(6,im.get_width(),7):
			var c=im.get_pixel(x,y)
			var a=c.get_luminance()
			dist.append(a)
			if a>.984:hi+=1
			if a<.007:lo+=1
	dist.sort()
	var n=dist.size()
	var values=Vector3(dist[n/12],dist[n/2],dist[n*11/12])
	print("METER ",key," ",values," air ",snappedf(g.zone.env.fog_depth_end,.1)," shadows ",lo," clipped ",hi," of ",n)
	data[key]=values
	t.check(hi<n*.024 and lo<n*.24,"retain details and highlights "+key)

func compare():
	var flags=OS.get_cmdline_user_args()
	fast=flags.has("--quick")
	stamp="lightA_" if flags.has("--before") else "lightB_"
	if flags.has("--hd"):
		root.size=Vector2i(1920,1080)
		stamp="hd_"+stamp
		await t.wait_frames(6)
	var at=await stage(4.,-114.)
	for row in [["north",13.4,0],["skylight",12.76,1],["rain",14.,3],["street",22.03,0],["frost",12.9,4]]:
		await frame(row[0],at,Vector3(0.,1.57,0.),Vector3(.115,.025,-1.),row[1],row[2],18,58.)
	if g.zone.get("lanterns")!=null:
		var light=g.zone.streetlights[0]
		var lamp=g.zone.lanterns.shell
		var tri=lamp.get_meta("triangles")
		t.check(tri==[520,140,40],"three distance tiers on the ribbed lamp "+str(tri))
		t.check(light is SpotLight3D and light.global_basis.z.y>.999,"reflector points down")
		t.check(g.zone.streetlights.filter(func(l):return l is SpotLight3D).size()>=24,"lanterns along both ends of the road")
		time_at(8,10.4,1)
		t.check(light.light_energy==0. and g.zone.lanterns.pool==0.,"local lamp off in daylight")
		t.check(g.zone.post.material_override.get_shader_parameter("broken_light")>.15,"patchy light under scattered cloud")
		time_at(8,12.4,3)
		t.check(g.zone.post.material_override.get_shader_parameter("broken_light")<.001,"no hard beams under storm")
		time_at(8,22.4,0)
		t.check(light.light_energy>=4. and g.zone.lanterns.pool>=.99,"matching lamp, lens and spill after dark")
		var p=light.global_position+Vector3.UP*.268
		for row in [["fixture",12.],["lens",21.]]:
			await frame(row[0],p,Vector3(1.412,-.55,-.48),Vector3(-1.412,.551,.48),row[1],1,10,33.)
	at=await stage(-5000.,150.)
	await frame("spire",W.A,Vector3(70.,1.708,12.749),Vector3(.7,19.9,-83.7),15.24,1,18,51.)
	await frame("esplanade",W.A,Vector3(235.,2.2,2.),Vector3(-100.,4.,-8.),12.35,0,11,44.)
	await frame("roofs",W.A,Vector3(230.,85.,112.),Vector3(-156.,-62.,-171.),8.93,1,18,56.)
	if not fast:
		await frame("refuge",W.A,Vector3(234.,2.2,1.),Vector3(-103.,3.,-4.),22.1,1,18,47.)
		await frame("winter",W.A,Vector3(81.,1.63,6.),Vector3(-8.,8.,-77.),13.82,1,24,54.)
	at=await stage(4484.,1482.)
	await frame("homes",M.ORIGIN,Vector3(-182.2,1.65,-21.4),Vector3(19.2,4.551,-8.6),14.23,0,11,65.)
	var door=M.ORIGIN+M.DOORS[M.HOSPITAL]
	at=await stage(door.x,door.z-7.)
	port.opened[M.HOSPITAL]=true
	port.angles[M.HOSPITAL]=1.58
	port.leaves[M.HOSPITAL].rotation.y=1.58
	var bounce=port.root.find_children("WindowReturn*","SpotLight3D",true,false)
	if g.zone.get("lanterns"):t.check(bounce.size()==28,"hospital and shops receive window light")
	await frame("lobby",door,Vector3(.41,1.65,-6.65),Vector3(-3.61,-.26,-7.35),13.65,0,11,62.,true)
	await frame("doors",door,Vector3(.03,1.65,-7.),Vector3(.27,-.21,9.2),13.65,0,11,60.,true)
	var before=0.
	for node in bounce:before+=node.light_energy
	await frame("nightward",door,Vector3(.42,1.65,-6.64),Vector3(-3.62,-.26,-7.35),22.31,1,11,62.,true)
	if g.zone.get("lanterns"):
		var after=0.
		for node in bounce:after+=node.light_energy
		print("APERTURES ",bounce.size()," aggregate energies ",before," ",after)
		t.check(before>10. and after<before*.025,"window light follows the clock")
	if not fast:
		at=await stage(-1001.,193.)
		await frame("orchard",at,Vector3.UP*1.55,Vector3(1.29,-.119,-1.933),13.17,1,8,61.)
		at=await stage(-2350.,-4850.)
		await frame("saddle",at,Vector3.UP*1.6,Vector3(-1.,.15,-.76),9.16,1,8,58.)
		at=await stage(-3340.,-5770.)
		await frame("divide",at,Vector3.UP*2.,Vector3(1.21,-.36,.87),13.54,0,10,55.)
	t.check(data.north.y>data.street.y+.15 and data.north.y>data.rain.y,"road under clear sun, rain and night")
	t.check(data.frost.z-data.frost.x<data.north.z-data.north.x,"dense fog suppresses distant contrast")
	t.check(data.lobby.y>data.nightward.y+.027 and data.doors.z>data.nightward.z,"indoor daylight responds to opening and clock")
