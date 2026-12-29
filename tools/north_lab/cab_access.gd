extends RefCounted
# Keep the authoritative seat at a valid save point. Only the skinned actor
# moves over the sill; a moving door never carries the collision capsule.
enum {STILL, ENTER, EXIT, CHANGE}
const NAMES=["驾驶位","副驾","左后座","右后座"]
var phase=STILL
var age=0.
var duration=0.
var start=Vector3.ZERO
var finish=Vector3.ZERO
var bearing=0.
var switch_to=-1
var exit_index=-1
var close_after=false
var cranking=0.
var hand_time=0.
var hand_side=0.
var blend=1.
var roll_in=0.
var eye_track=Vector3.ZERO
var head_turn=0.
var user

func busy():return phase!=STILL or cranking>0.

func count(m):return 4 if m.site<0 else m.fleet.road.Sites.seats(m.site)

func latch(m,i):
	return m.opened[i+2] if m.site<0 else m.fleet.doors.has(m.site,i)

func open_index(m):
	for i in count(m):
		if latch(m,i):return i
	return -1

func set_door(m,i,want):
	if count(m)==1:return
	if i>=count(m) or latch(m,i)==want:return
	if m.site<0:
		m.opened[i+2]=want
		if want:m.panel_sound(i+2,true)
	else:m.fleet.doors.toggle(m.fleet,m.fleet.live[m.site],i)
	hand_time=.43
	hand_side=1. if i%2==0 else -1.

func ready(m):
	if m.site<0:return m.angles.max()<.001 and not m.opened.has(true)
	return not m.fleet.doors.moving.has(m.site) and not m.fleet.doors.state.has(m.site)

func cue(m):
	if phase==ENTER:return "正在落座"
	if phase==EXIT:return "正在下车"
	if phase==CHANGE:return "移到"+NAMES[switch_to]
	if cranking>0.:return "正在点火"
	if m.water.stopped or absf(m.speed)>.08:return ""
	if latch(m,m.seat):return "E  关门     F  下车     C  换座"
	var other=open_index(m)
	if other>=0:return NAMES[other]+"车门未关     C  换座     F  下车"
	if not ready(m):return ""
	if m.seat!=0:return NAMES[m.seat]+"    C  换座    E  开门    F  下车    Tab  储物"
	return ""

func clear(g):
	if phase!=STILL and is_instance_valid(g.actor):
		g.actor.position=Vector3.ZERO
		g.actor.rotation.y=PI
	phase=STILL;age=0.;blend=1.;roll_in=0.;hand_time=0.;cranking=0.
	switch_to=-1;exit_index=-1;head_turn=0.

func board(g,m,index):
	var p=m.matrix().affine_inverse()*g.pawn.position
	var yaw=angle_difference(m.heading,g.yaw)
	var first=g.first
	g.active="";g.refresh()
	m.attach(g,index)
	if index==0:m.driven=true
	m.engine.mounted(m,true)
	m.speed=0.;m.steer=0.
	g.first=first;g.yaw=m.heading;g.pitch=-.13;m.yaw_offset=0.
	begin(g,ENTER,p,m.seating(),.97)
	bearing=yaw
	g.actor.position=p-m.seating()
	g.actor.rotation.y=PI+yaw
	blend=0.
	if count(m)==1:
		g.notify("I 点火    F 离座    Tab 储物",2.1);return
	g.notify(NAMES[index]+"    E 关门    C 换座    F 下车",2.1)

func begin(g,action,a,b,seconds):
	user=weakref(g)
	phase=action;start=a;finish=b;age=0.;duration=seconds
	eye_track=a

func request_exit(g,m,index,p):
	exit_index=index
	close_after=index<4 and not latch(m,index)
	if index<4:set_door(m,index,true)
	elif index==4:m.opened[1]=true
	if m.seat==0:
		m.engine.cut=true;m.engine.stop_engine();m.reset_tach()
	begin(g,EXIT,m.seating(),m.matrix().affine_inverse()*p,1.08)
	bearing=PI if index==4 else (PI*.5 if index%2==0 else -PI*.5)

func swap(g,m):
	if absf(m.speed)>.08 or m.water.stopped:
		g.notify("停稳后再换座");return
	if count(m)<2:
		g.notify("单人座");return
	if m.seat==0 and m.engine.mode=="running":
		g.notify("先按 I 熄火再换座");return
	switch_to=(m.seat+1)%count(m)
	begin(g,CHANGE,m.seating(),m.seat_offset(switch_to),.73)

func finish_swap(g,m):
	m.seat=switch_to
	m.ride.rest();m.reset_tach();m.steer=0.;m.speed=0.
	m.engine.mounted(m,true)
	if m.seat==0:
		m.driven=true
		m.ride.weigh(g,m)
	g.pawn.transform=m.matrix().translated_local(m.seating())
	g.kit.previous=g.pawn.position
	m.yaw_offset=0.
	g.notify(NAMES[m.seat]+"    "+("I 点火" if m.seat==0 else "C 换座"))

func control(g,m,code):
	if busy() or g.lock:return
	if code in [KEY_C,KEY_E] and count(m)==1:return
	match code:
		KEY_E:
			if absf(m.speed)>.08:g.notify("先停稳车辆");return
			if m.engine.mode=="running":g.notify("先按 I 熄火再开门");return
			set_door(m,m.seat,not latch(m,m.seat))
		KEY_C:swap(g,m)
		KEY_F:m.leave(g,true)
		KEY_I:
			if m.seat!=0:g.notify("按 C 换到驾驶位");return
			if not ready(m):
				g.notify("请先关好车门和舱盖");return
			var was=m.engine.mode
			m.engine.toggle(g,m)
			if was!="running" and m.engine.mode=="running":
				cranking=.43
				user=weakref(g)

func tick(m,dt):
	hand_time=maxf(0.,hand_time-dt)
	cranking=maxf(0.,cranking-dt)
	if phase==STILL:return
	var g=user.get_ref()
	if not g or m.seat<0:return
	age=minf(duration,age+dt)
	var u=age/duration
	if phase==EXIT:
		# Do not stand through a closed door. The same swept standing
		# volume used when selecting this side is checked again on release.
		u=smoothstep(.29,1.,u)
	if phase==CHANGE:
		var t=smoothstep(0.,1.,u)
		eye_track=start.lerp(finish,t)+Vector3(0.,.042,-.092)*sin(PI*t)
		head_turn=.41*signf(start.x-finish.x)*sin(PI*t)
		roll_in=.42*sin(PI*t)
	else:
		var board_phase=u if phase==ENTER else 1.-u
		var in_pos=finish if phase==ENTER else start
		var out_pos=start if phase==ENTER else finish
		var side=-1. if out_pos.x<0. else 1.
		var sill=Vector3(side*maxf(absf(in_pos.x)+.59,1.048),lerpf(out_pos.y,in_pos.y,.45),in_pos.z+.056)
		if m.open_craft():
			sill=Vector3(side*.36,in_pos.y+.122,in_pos.z)
		elif m.site>=0 and m.shell.entry.has("layout"):
			sill.x=side*(m.shell.size.x*.5+.14)
			sill.y=lerpf(out_pos.y,in_pos.y,.74)
		if exit_index==4:sill=Vector3(0.,in_pos.y,1.72)
		if board_phase<.44:eye_track=out_pos.lerp(sill,smoothstep(0.,.44,board_phase))
		else:eye_track=sill.lerp(in_pos,smoothstep(.44,1.,board_phase))
		blend=smoothstep(.135,.75,board_phase)
		roll_in=sin(PI*smoothstep(.16,.96,board_phase))
		head_turn=lerp_angle(bearing,side*.69,smoothstep(0.,.4,board_phase))*(1.-smoothstep(.42,.95,board_phase))
	g.actor.position=eye_track-m.seating()
	g.actor.rotation.y=PI+head_turn
	if age<duration:return
	if phase==CHANGE:finish_swap(g,m)
	if phase==EXIT:
		var index=exit_index
		var pt=m.exit_at(g,index)
		if pt==null:
			clear(g);g.notify("落脚点被挡住了，换一侧下车");return
		if close_after:set_door(m,index,false)
		m.step_out(g,index,pt)
	clear(g)

func pose(m):
	var seated=m.rider.seated
	if not is_instance_valid(seated):return
	seated.influence=blend
	seated.duck=roll_in
	seated.sill=0. if phase==CHANGE or m.open_craft() else (1. if m.seat%2==0 else -1.)*roll_in
	seated.latch_arm=hand_side*sin(PI*hand_time/.43)
	seated.key_arm=sin(PI*cranking/.43)
	seated.seat=switch_to if phase==CHANGE and age>duration*.5 else m.seat

func view(g,m):
	if phase==STILL:return
	if g.first:
		var eye=eye_track+Vector3(0.,lerpf(1.603*g.identity.factor(),1.218,blend)-.185*roll_in,-.069*roll_in)
		g.cam.transform=m.matrix().translated_local(eye)*Transform3D(Basis.from_euler(Vector3(g.pitch-.19*roll_in,m.yaw_offset+head_turn,0.)),Vector3.ZERO)
	else:
		var eye=m.matrix()*(eye_track+Vector3.UP*lerpf(1.22,.93,blend))
		var side=-1. if eye_track.x<0. else 1.
		var boom=m.matrix().basis*Vector3(side*2.46,.81,2.47)
		var at=eye+boom
		var hit=g.cast(eye,at,[m.body])
		if hit:at=hit.position-boom.normalized()*.13
		if eye.distance_squared_to(at)>.022:
			var framing=Transform3D(Basis.IDENTITY,at).looking_at(eye)
			var weight=1.-smoothstep(.53,1.,blend)
			g.cam.global_transform=g.cam.global_transform.interpolate_with(framing,weight)
