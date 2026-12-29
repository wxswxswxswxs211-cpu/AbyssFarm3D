extends RefCounted
# The inspection trolleys turn short of the damaged Station Street yard.
# A car runs on its own half, out and back, with a physical cab only in
# nearby streamed strips. Chainage continues to advance out of sight.
const Rail=preload("res://rail_plan.gd")
const Car=preload("res://relief_cab.gd")
const HALT=Vector2(-4180.,3830.)
const QUAY=Vector2(4350.,1664.)
const TOP=14.4
const END=12.5
const BRAKE=1.69
const ALERT=99.
const Y=Vector3.UP
var stops=[]
var cars=[]
var signals={}
var t=.0

class Run:
	var dir=1
	var s=.0
	var v=.0
	var index=1
	var rest=.0
	var paused=false
	var cab
	var last_joint=-1.
	var alarm=-1
	var last_block=.0
	func release():
		if cab:cab.release();cab=null
		alarm=-1

func prepare():
	if cars or Rail.distance<100.:return
	var farm=Rail.locate(HALT).z
	var dock=Rail.locate(QUAY).z
	stops=[[299.,farm+1.36,12200.],[12400.,dock+8.63,Rail.distance-94.]]
	for i in 2:
		var c=Run.new()
		c.s=stops[i][1]-91.-i*54.;c.v=11.3-i
		cars.append(c)

func record():
	prepare()
	var list=[]
	for c in cars:list.append([c.s,c.v,c.dir,c.index,c.rest])
	return list

func valid(d):
	if not d.has("relief_runs"):return true
	prepare()
	var a=d.relief_runs
	if not a is Array or a.size()!=2 or not stops:return false
	for i in 2:
		var row=a[i]
		if not row is Array or row.size()!=5:return false
		for v in row:
			if typeof(v) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(v):return false
		if row[1]<.0 or row[1]>TOP or row[4]<.0 or row[4]>END:return false
		if row[2]!=1 and row[2]!=-1:return false
		if floorf(row[3])!=row[3] or row[3]<0 or row[3]>2:return false
		var j=int(row[3]);var k=j-int(row[2])
		if k<0 or k>2:return false
		var lo=stops[i][mini(k,j)];var hi=stops[i][maxi(k,j)]
		if row[0]<lo-.004 or row[0]>hi+.004:return false
		if row[4]>.0 and (row[1]>.0 or absf(row[0]-stops[i][k])>.004):return false
	return true

func restore(d,g=null):
	for r in cars:r.release()
	cars.clear();t=.0;prepare()
	for i in d.get("relief_runs",[]).size():
		var row=d.relief_runs[i]
		var c=cars[i]
		c.s=row[0];c.v=row[1];c.dir=int(row[2])
		c.index=int(row[3]);c.rest=row[4]
	# Legacy saves can put the traveller exactly where today's stock
	# schedule would create the first trolley. Stage the new timetable
	# upstream, without moving either player or wagon or editing the save.
	if g and not d.has("relief_runs"):
		for c in cars:
			for j in 3:
				var at=Rail.at(c.s)
				if minf(at.distance_to(g.pawn.position),at.distance_to(g.motor.position))>10.:break
				c.s-=55.


func preview(g,id):
	if not g.field_test or not g.coast_test or g.port_test or id not in [32,33]:return
	prepare()
	var i=id-32
	var c=cars[i]
	c.release()
	c.dir=1;c.index=1;c.v=10.6;c.rest=.0
	c.s=stops[i][1]-(64. if i==0 else 99.)
	c.paused=false;c.last_block=.0;c.last_joint=-1.
	stream(g)

func clearance(c,point:Vector3,half_x,half_z,axis,place:Vector3):
	if point.distance_squared_to(place)>ALERT*ALERT:return INF
	var projection=Rail.locate(Rail.mark(point))
	var h=projection.z
	if h<.0:return INF
	# A car parked across the line spans more of the track width and
	# less of its length than the same car pointing along the rails.
	var a=(h-c.s)*c.dir
	var face=Rail.mark(Rail.at(h+1.)-Rail.at(h-1.)).normalized()
	var along=absf(face.dot(axis));var across=absf(face.cross(axis))
	if projection.x>1.536+half_x*along+half_z*across:return INF
	var len=4.35+half_z*along+half_x*across
	if a< -len:return INF
	return maxf(.0,a-len)

func step(g,c,i,dt):
	if c.rest>.0:
		c.rest=maxf(.0,c.rest-dt);return
	var goal=stops[i][c.index]
	var remaining=absf(goal-c.s)
	var place=Rail.at(c.s)
	var gap=INF
	if g.motor.seat<0:gap=clearance(c,g.pawn.position,.424,.424,Vector2.RIGHT,place)
	var m=g.motor
	if m.position.distance_squared_to(place)<ALERT*ALERT:
		var forward=Vector2(sin(m.heading),cos(m.heading))
		gap=minf(gap,clearance(c,m.position,1.067,2.613,forward,place))
	if gap<.35:c.last_block=.91
	else:c.last_block=maxf(.0,c.last_block-dt)
	c.paused=c.last_block>.0
	var limit=minf(TOP,sqrt(maxf(.0,2.*BRAKE*remaining)))
	if gap<INF:limit=minf(limit,sqrt(5.325*gap))
	if c.paused:limit=.0
	var old=c.v
	var decel=2.9 if gap<remaining else BRAKE
	c.v=move_toward(c.v,limit,(1.08 if limit>c.v else decel)*dt)
	var shift=.5*(old+c.v)*dt
	if shift>=gap:
		shift=gap;c.v=.0
	if shift>=remaining-.0001 and gap>=remaining and not c.paused:
		c.s=goal;c.v=.0
		c.rest=END if c.index==1 else 7.5
		if c.index!=1:c.dir=-c.dir
		c.index+=c.dir
	else:c.s+=c.dir*minf(shift,remaining)

func height_at(g,s):
	var a=Rail.at(s)
	a.y=g.region.ground_at(a.x,a.z)
	return a

func update_cab(g,c,i,dt):
	var at=Rail.at(c.s)
	var dist=at.distance_squared_to(g.pawn.position)
	if dist>523.*523.:
		if c.cab:c.release()
		return
	if not c.cab:
		if dist>458.*458.:return
		c.cab=Car.new();c.cab.assemble(g,i)
	var from=height_at(g,c.s-2.206)
	var to=height_at(g,c.s+2.206)
	at.y=(from.y+to.y)*.5
	c.cab.align(g,at,(to-from).normalized(),c)
	c.alarm=-1
	var alarm_at=Vector3.INF
	for j in Rail.crossing.size():
		var record=Rail.crossing[j]
		var advance=(record[0]-c.s)*c.dir
		if advance< -10. or advance>maxf(27.,6.1*c.v):continue
		c.alarm=j
		alarm_at=height_at(g,record[0])+Y*1.91
		break
	if dt>.0:c.cab.audio(g,c,dt,alarm_at)

func hush():
	for c in cars:
		if c.cab:c.cab.hush()

func light_signals():
	for n in signals.keys():
		var pair=signals[n]
		if not is_instance_valid(pair[0]):signals.erase(n);continue
		var active=cars[0].alarm==n or cars[1].alarm==n
		for j in pair.size():
			pair[j].visible=active and j%2==int(t*2.7)%2

func stream(g):
	prepare()
	for i in cars.size():update_cab(g,cars[i],i,.0)
	if cars:light_signals()

func tick(g,dt):
	if g.inspection or g.frozen or g.play.atlas:
		hush();return
	prepare()
	t+=dt
	for i in cars.size():
		var c=cars[i]
		var left=dt
		while left>.0:
			var h=minf(.082,left)
			step(g,c,i,h)
			left-=h
		update_cab(g,c,i,dt)
	if cars:light_signals()
