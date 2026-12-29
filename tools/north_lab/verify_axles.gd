extends "res://verify_grip.gd"

const Axles=preload("res://running_gear.gd")
const SITES=preload("res://road_sites.gd")
var delta_max=0.

func trial(id,seconds,rate=60):
	m.speed=0.;m.steer=0.;m.rpm=0.;m.gear=0;m.shift_remaining=0.
	m.ride.rest();m.ride.weigh(g,m)
	m.heading=PI*.5;m.position=LANE;m.slope=Vector2.ZERO
	m.fuel=6.;m.contacts.reset()
	m.sync_body()
	for i in roundi(seconds*rate):
		step_(0.,1.,false,1./rate)
	t.check(m.speed>3.7 and m.contacts.walls==0,"straight pull "+id)
	return m.speed

func measure(id):
	var ax=m.ride.axles
	var kmh=trial(id,1.5)*3.6
	var model=m.shell.detail
	var peak=0.
	for i in 4:
		var wheel=model.wheels[i][0]
		var contact=wheel.global_position-Vector3.UP*(ax.radius+.008)
		var miss=contact.distance_to(m.ride.contact[i])
		peak=maxf(miss,peak)
		t.check(miss<.026,"tyre and printed track "+id+" "+str(i))
	var origin=m.position
	for i in 140:
		step_(0.,0.,true)
		if is_zero_approx(m.speed):break
	var stopping=m.position.distance_to(origin)
	t.check(is_zero_approx(m.speed) and stopping>1. and stopping<7.8,"brake "+id)
	# In a constant-radius right bend, the near wheel traces a shorter
	# arc. On reverse the same chord must unwind both tyres exactly.
	ax.angles(.44)
	t.check(ax.steering[1]>.44 and ax.steering[0]<.44,"differential lock "+id)
	var centres=Vector2(ax.span/tan(ax.steering[0])-ax.track,ax.span/tan(ax.steering[1])+ax.track)
	t.check(absf(centres.x-centres.y)<.0001,"one turn centre "+id)
	ax.rolls.fill(0.);ax.rotate_wheels(.26,1./centres.x)
	t.check(absf(ax.rolls[0])>absf(ax.rolls[1]) and absf(ax.rolls[0])>absf(ax.rolls[2]) and absf(ax.rolls[2])>absf(ax.rolls[3]),"wheel paths "+id)
	ax.rotate_wheels(-.26,1./centres.x)
	t.check(absf(Array(ax.rolls).min())<.00001 and absf(Array(ax.rolls).max())<.00001,"reversible contact "+id)
	ax.angles(-.44)
	t.check(ax.steering[0]<-.44 and ax.steering[1]>-.44,"left radius "+id)
	var slow=trial(id,1.5,30);var fast=trial(id,1.5,120)
	t.check(absf(slow-fast)<.14,"30 vs 120 Hz "+id)
	delta_max=maxf(delta_max,absf(slow-fast))
	print("RUNNING ",id," mass %.0f track %.3f span %.3f radius %.3f launch %.2f km/h brake %.3f m lock %.2f m err %.2f mm rate %.3f m/s"%[ax.weight,ax.track*2.,ax.span,ax.radius,kmh,stopping,centres.x,peak*1000.,absf(slow-fast)])
	return [kmh,stopping,centres.x]

func trip():
	if not OS.get_cmdline_user_args().has("--motor") or FileAccess.file_exists("user://tishina_auto.json"):quit(2);return
	change_scene_to_file("res://review.tscn");await scene_changed
	for i in 8:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base;e=g.encounter
	g.running_tests=true;g.field_test=false
	ride=m.ride;trail=ride.marks
	lane()
	var reports={}
	reports.quay_estate=measure("quay_estate")
	var rd=m.fleet.road
	for slot in [17,16,19,27]:
		if m.site>=0:
			var home_row=SITES.fresh(m.site)
			m.position=SITES.origin(home_row);m.heading=home_row.yaw
		else:m.position=b+Vector3(14.,.008,7.)
		m.slope=Vector2.ZERO;m.speed=0.
		m.release(g)
		var row=SITES.fresh(slot)
		row.fault=0;row.fuel=6.
		rd.rows[slot]=row
		rd.mount(g,m,slot,0)
		m.tick(1.1)
		secure_driver()
		var id=SITES.START[slot][0]
		t.check(m.ready_to_move() and m.shell.detail.kind==id,"frame ready "+id)
		reports[id]=measure(id)
	m.release(g)
	t.check(reports.car[0]<reports.quay_renault[0] and reports.quay_bmw[0]>reports.car[0],"mass and power split")
	t.check(reports.quay_porsche[2]<reports.quay_estate[2],"short sports wheelbase")
	t.check(m.ride.axles.track==.82 and m.ride.axles.radius==.33,"recover wagon dimensions after parking")
	print("RESULT %d checks, %d failures"%[t.count,t.errors])
	await t.finish()
