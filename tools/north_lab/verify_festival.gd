extends "res://verify_airfield.gd"
const S=preload("res://town_light.gd")
const A=S.A
const FILE="user://square-snowfall.json"
var park

func views():
	if not photos:return
	for i in 141:
		g.region.tick(g,.016)
		if not g.region.queue:break
		await process_frame
	for row in [
		[3,841,"spring",Vector3(-1.22,1.73,-18.483),Vector3(.129,6.021,.371),49.],
		[10,791,"kiosk",Vector3(1.452,1.511,5.94),Vector3(-.28,1.641,15.23),54.],
		[10,847,"card",Vector3(-.372,1.474,10.37),Vector3(.0,1.197,11.79),50.],
		[16,982,"autumn",Vector3(-9.247,1.588,-10.437),Vector3(1.83,2.21,.21),55.],
		[16,1065,"dusk",Vector3(-16.952,2.054,-12.057),Vector3(.0,5.538,.0),53.],
		[25,879,"winter",Vector3(4.96,1.702,-18.47),Vector3(.0,5.808,.0),48.],
		[25,1002,"blue",Vector3(-2.133,1.832,-19.542),Vector3(.0,5.698,.0),48.],
		[25,1038,"street",Vector3(-18.313,1.88,-25.25),Vector3(2.2,5.239,-2.88),38.],
		[25,918,"friends",Vector3(-10.111,1.271,-2.842),Vector3(-7.789,1.116,-5.175),51.],
		[25,1062,"stall",Vector3(-6.207,1.622,12.54),Vector3(-5.715,1.294,14.85),54.],
		[25,1086,"crown",Vector3(-5.8,1.661,12.105),Vector3(-1.431,5.958,2.256),69.],
		[25,1070,"panel",Vector3(3.76,1.609,-5.316),Vector3(2.844,1.492,-3.168),48.],
		[25,1070,"snow",Vector3(15.76,13.484,-24.24),Vector3(.0,3.48,.16),49.],
		[25,1320,"midnight",Vector3(-1.749,1.793,-19.44),Vector3(.0,5.894,.0),45.]
	]:
		await calendar(row[0],row[1])
		air.set_weather(g,0,true);g.zone.paint_sky();g.region.weather(g)
		park.p.update_weather()
		await show_at(row[2],A+row[3],A+row[4],row[5])
	await calendar(11,822)

func point_to(at:Vector3,feet):
	t.head(feet,.0,.0)
	var dir=g.eye().direction_to(at)
	t.head(feet,atan2(-dir.x,-dir.z),asin(dir.y))

func pick(want,at):
	var feet=at-Z*1.074;feet.y=A.y+.042
	point_to(at,feet)
	var key=g.focused()
	t.check(key==want,"F target "+want+" got "+key)
	if key!=want:return
	g.prompts=g.action_hint(key);t.press_key(KEY_F);g.timeline(1.247)

func seasons():
	var fir=park.fir
	t.check(fir.bulb_total>260 and fir.crown!=null and fir.lamps.size()==4,"garland "+str(fir.bulb_total))
	for n in 4:
		await calendar(2+7*n,800)
		t.check(park.walker.visible==(n==3),"snow figure "+str(n))
		var beds=0
		for j in 3:
			if park.festive[j].visible:beds+=1
		t.check((beds==1 if n!=3 else beds==0) and (n==3 or park.festive[n].visible),"flowerbeds "+str(n))
		t.check(fir.full==(n==3),"day relay "+str(n)+" sun "+str(air.daylight))
		pick(S.POST,S.CARD)
		t.check(g.note==S.LETTERS[n],"letter "+str(n)+" "+g.note)
		await calendar(2+7*n,1331)
		t.check(fir.full and park.spark.visible and fir.colors[0][0].emission_energy_multiplier>.1 and fir.lamps[0].light_energy>.4,"dusk relay "+str(n))
		pick(S.KEY,S.PANEL)
		t.check(not fir.full and park.mode==-1 and not park.spark.visible and fir.lamps[0].light_energy==.0 and fir.colors[0][0].emission_energy_multiplier==.0,"off")
		pick(S.KEY,S.PANEL)
		t.check(fir.full and park.mode==1,"on")
		park.mode=0
		await process_frame
	await calendar(10,768)
	var feet=park.walker.global_position
	t.head(feet,.0,.0)
	await calendar(25,832)
	t.check(not park.walker.visible,"do not bury the visitor")
	t.head(feet+X*2.,.0,.0)
	park.tick(g,.21)
	await physics_frame
	t.check(park.walker.visible and not park.winter_shape.disabled,"snow comes after moving clear")
	await calendar(10,768)
	await physics_frame
	t.check(not park.walker.visible and park.winter_shape.disabled,"thaw removes obstacle")
	var side=S.PANEL+Z*1.14;side.y=A.y+.047
	point_to(S.PANEL,side)
	t.check(g.focused()!=S.KEY,"cannot switch from behind")
	t.head(A-X*13.,.0,-.23)
	t.check(not park.focus(g),"no distant control")

func seats():
	t.check(park.seats.size()==12,"all seats")
	for n in park.seats.size():
		var row=park.seats[n];var q=row[0];var face=row[1]
		t.head(q+Vector3(.0,-.44,face*.957),.0 if face>0 else PI,-.739)
		var near=g.rest_seat.target(g)
		t.check(near and g.rest_seat.point.distance_to(q)<.044,"target "+str(n))
		if not near:continue
		g.rest_seat.enter(g)
		t.check(g.rest_seat.sitting and g.rest_seat.at_square,"sit "+str(n))
		if not g.rest_seat.sitting:continue
		g.energy=47.
		g.rest_seat.tick(g,.671)
		t.check(g.energy>49. and g.rest_seat.sitting,"recover "+str(n))
		g.rest_seat.leave(g)

func shopping():
	var pos=A+Vector3(5.706,.044,13.242)
	t.check(g.region.covered(pos) and not g.life.enclosed(),"covered tea counter")
	t.check(g.region.covered(pos-X*11.4) and not g.region.covered(pos-Z*1.18),"awning edge")
	for key in S.STOCK:
		var at=S.STOCK[key][1]
		var support=g.cast(at+U*.03,at-U*.061)
		t.check(support and absf(support.position.y-at.y)<.014,"supported "+key)
		pick(key,at+U*g.drop_height(key)*.432)
		t.check(g.owns(key),"in pocket "+key)
	pick(S.KEY,S.PANEL)
	t.check(park.mode==1,"manual")
	t.check(g.store_game(FILE),"save")
	var data=FileAccess.get_file_as_string(FILE)
	var d=JSON.parse_string(data)
	var old=d.duplicate(true);old.port.erase("tree_lights")
	t.check(g.street.valid(old) and g.street.valid(old),"valid legacy square")
	for v in [null,false,3,1.1,"yes",[]]:
		var bad=d.duplicate(true)
		bad.port.tree_lights=v
		t.check(not g.street.valid(bad),"reject "+str(v))
	await warp(g.START)
	t.check(not park.p and not park.fir and not park.seats,"unload")
	await warp(pos)
	t.check(park.fir and park.fir.full and park.mode==1,"preserve on revisit")
	park.mode=-1;park.tick(g,.0,true)
	g.restore(FILE);await t.wait_frames(2)
	t.check(park.mode==1 and park.fir.full and FileAccess.get_file_as_string(FILE)==data,"read back manual switch")
	for id in S.STOCK:t.check(g.owns(id) and not g.drops[id].visible,"kept "+id)
	g.region.port.restore(g,old)
	t.check(park.mode==0 and not old.port.has("tree_lights"),"old save inherits timer")

func stroll():
	await physics_frame
	arrive(A+Vector3(-3.729,.09,-18.285))
	walk_to(A+Vector3(-3.72,.041,-4.71),"under lights",.154)
	walk_to(A+Vector3(-4.446,.041,8.94),"walk by fir")
	walk_to(A+Vector3(-5.663,.041,13.407),"fruit stall")
	walk_to(A+Vector3(-5.67,.041,9.533),"leave roof")
	walk_to(A+Vector3(5.49,.041,9.522),"cross court")
	walk_to(A+Vector3(5.52,.041,13.42),"tea stall")
	walk_to(A+Vector3(2.483,.041,9.466),"to postbox")
	walk_to(A+Vector3(.0,.041,10.636),"read")
	walk_to(A+Vector3(-3.68,.041,1.083),"return path")

func run():
	await start("garland","fest")
	g.running_tests=true
	await calendar(11,822);air.set_weather(g,0,true)
	await warp(A+Vector3(-3.791,.08,-18.26))
	park=g.region.port.square
	t.check(park.p!=null and park.mode==0,"market streamed")
	await views()
	await stroll()
	await seasons()
	seats()
	await shopping()
	end()
