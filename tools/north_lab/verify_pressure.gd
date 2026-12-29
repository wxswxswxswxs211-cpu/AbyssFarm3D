extends SceneTree
# Ordinary build, empty profile. Approach the same five doors in daylight.
# Only the start on each street and the weather are assigned. Normal movement,
# noise, attacks, wounds and collision are left on. No equipment is granted.
const P=preload("res://port_layout.gd")
const TOWN=preload("res://cedar_post.gd")
const BAY=preload("res://quay_shutters.gd")
const VISITS={
	"village":[TOWN.DOOR,1.,"cedar"],
	"street":[P.ORIGIN+P.DOORS[P.CLINIC],1.,"port:0"],
	"west":[P.ORIGIN+P.DOORS[P.POLICE],-1.,"port:2"],
	"ward":[P.ORIGIN+P.DOORS[P.HOSPITAL],1.,"port:5"],
	"garage":[BAY.DOOR,1.,""]
}
var t=preload("res://checks.gd").new()
var g
var zone=""
var e
var seen={}
var inside_seen={}
var chasing={}
var peak=0
var peak_visible=0
var frames=[]
var stamp=0
var first=-1.
var start_frame=0
var arrived=false
var entered=false
var gait="jog"
var selected=false
var initial=-1.
var alert_gap=INF
var first_agent=""
var first_mode=""
var contacts_at_start=0
var life_id=0
var fell=false
var last_pos=Vector3.ZERO
var last_hp=0
var dash=false
var sprinting=false
var ran=false
var night=false
var flank=false

# A normal death advances the life counter and relocates the pawn in one tick.
# Track only this survivor, including during the F press and the exit observation.
func sample():
	if fell:return false
	if g.identity.style.life!=life_id or g.hp<=0:
		fell=true
		print("FELL ",zone," id=",life_id," -> ",g.identity.style.life," previous_hp=",last_hp," reason=",g.identity.last_death," entered=",entered)
		return false
	last_pos=g.pawn.position;last_hp=g.hp
	if sprinting and g.zone.steps.last_motion=="stride/sprint":ran=true
	return true

func _initialize():call_deferred("start")
func start():
	var args=OS.get_cmdline_user_args()
	dash=args.has("--dash")
	night=args.has("--night")
	flank=args.has("--flank")
	for mode in ["walk","crouch","crawl","sprint"]:
		if args.has("--pace-"+mode):gait=mode
	for site in VISITS:
		if args.has("--area-"+site):zone=site
	if zone=="" or FileAccess.file_exists("user://tishina_auto.json") or FileAccess.file_exists("user://street_01.json"):
		printerr("FRESH PROFILE AND ONE --area-* REQUIRED");quit(2);return
	change_scene_to_file("res://review.tscn")
	await scene_changed
	g=current_scene;t.g=g;e=g.encounter
	await t.wait_frames(3)
	t.check(g.identity.locked and g.portrait_stage==null and not g.running_tests and not g.field_test,"normal random start")
	await t.wait_frames(5)
	t.check(e.active and g.identity.locked and g.active=="","fresh life with no weapon")
	await visit()
	g.set_physics_process(false)
	print("RESULT %d checks, %d failures"%[t.count,t.errors])
	await t.finish()

func render_time():
	var now=Time.get_ticks_usec()
	if stamp>0:frames.append(float(now-stamp)*.001)
	stamp=now

func press(code,down):
	var event=InputEventKey.new()
	event.keycode=code;event.pressed=down
	Input.parse_input_event(event)
	Input.flush_buffered_events()
func tap(code):press(code,true);press(code,false)
func indoor(pos):
	var q=pos-P.ORIGIN
	if zone=="garage" and q.x>394.16 and q.x<439.84 and q.z< -31.66 and q.z> -58.34:return true
	if zone=="village" and g.region.cedar.inside(pos):return true
	return P.indoor(pos)!=-1 or g.region.port.market.room(pos)!=-1
func watch():
	var n=0
	var alert=0
	if indoor(g.pawn.position):entered=true
	for id in e.residents:
		var z=e.residents[id]
		if z.hp<=0 or z.position.distance_to(g.pawn.position)>42.:continue
		if z.tracking or z.memory>0. or z.state in ["strike","stagger"]:
			alert+=1;chasing[id]=true
			if initial<0.:
				initial=float(g.frames-start_frame)/60.
				alert_gap=g.pawn.position.distance_to(z.position)
				first_agent=id
				first_mode="sight" if z.tracking else "search"
		var head=z.position+Vector3.UP*z.voice.position.y
		if g.cam.is_position_in_frustum(head) and g.cast(g.cam.position,head).is_empty():
			if first<0.:first=float(g.frames-start_frame)/60.
			n+=1;seen[id]=true
			if indoor(z.home):inside_seen[id]=true
	peak=maxi(peak,alert)
	peak_visible=maxi(peak_visible,n)

func visit():
	var site=VISITS[zone]
	var door=site[0]
	var out=site[1]
	var key=site[2]
	var p=door+Vector3(0.,.039,out*16.)
	# At exactly 16m east the tea-shop endpoint is inside the 5.8m
	# anti-pop guard. Move a quarter metre out to preserve the same roster.
	if flank:p=door+Vector3(16.25,.039,.92)
	if not g.first:tap(KEY_V)
	g.pawn.position=p;g.pawn.velocity=Vector3.ZERO;g.kit.previous=p
	g.yaw=PI*.5 if flank else 0. if out>0 else PI;g.pitch=-.09
	g.zone.shift.set_day(10);g.zone.shift.set_time(60. if night else 780.)
	g.zone.shift.set_weather(g,0,true);g.zone.shift.snow_depth=0.
	var micro=Time.get_ticks_usec()
	g.region.ensure(g)
	print("LOAD ",zone," ms=",(Time.get_ticks_usec()-micro)/1000.)
	await t.wait_frames(12)
	t.check(g.pawn.position.distance_to(p)<.6 and g.pawn.is_on_floor() and g.first,"same approach "+zone)
	var rooms=[]
	var roads=[]
	for id in e.residents:
		var z=e.residents[id]
		if z.hp>0 and z.home.distance_to(door)<=45.:
			if indoor(z.home):rooms.append(id)
			else:roads.append(id)
	print("LOCAL ",zone," rooms=",rooms," road=",roads)
	life_id=g.identity.style.life;sample()
	start_frame=g.frames
	process_frame.connect(render_time)
	match gait:
		"walk":press(KEY_CTRL,true)
		"sprint":press(KEY_SHIFT,true)
		"crouch":tap(KEY_C)
		"crawl":tap(KEY_X)
	contacts_at_start=g.zone.steps.events
	press(KEY_W,true)
	for i in {"walk":906,"crouch":1080,"crawl":1890}.get(gait,450):
		await physics_frame
		if not sample():break
		if i%6==0:watch()
		if g.zone.steps.events>contacts_at_start and g.zone.steps.last_motion=="stride/"+gait:selected=true
		var z=(g.pawn.position.z-door.z)*out
		var gap=g.pawn.position.x-door.x if flank and not arrived else z
		if dash and not sprinting and (gap<6. or initial>=0.):
			if gait=="crouch":tap(KEY_C)
			if gait=="crawl":tap(KEY_X)
			if gait=="walk":press(KEY_CTRL,false)
			press(KEY_SHIFT,true);sprinting=true
			print("DASH ",gait," door_m=",gap," alert=",initial)
		if gap<(.125 if flank else 1.3) and not arrived:
			arrived=true
			if key:
				press(KEY_W,false)
				var v=g.eye().direction_to(door+Vector3.UP*1.26)
				g.yaw=atan2(-v.x,-v.z);g.pitch=asin(v.y)
				for frame in 4:
					await physics_frame
					if not sample():break
				if fell:break
				print("DOOR ",zone," ",g.focused()," ",g.pawn.position-door)
				if g.focused()==key:tap(KEY_F)
				for frame in 42:
					await physics_frame
					if not sample():break
					if frame%6==0:watch()
				if fell:break
				g.yaw=0. if out>0 else PI;g.pitch=-.09
				press(KEY_W,true)
		if z< -2.93 or g.hp<=0 or g.pawn.position.distance_to(p)>35.:break
	press(KEY_W,false)
	if gait=="walk":press(KEY_CTRL,false)
	if gait=="sprint" or sprinting:press(KEY_SHIFT,false)
	for i in 50:
		if fell:break
		await physics_frame
		if not sample():break
		if i%6==0:watch()
	process_frame.disconnect(render_time)
	var end_hp=0 if fell else last_hp
	var end=last_pos-door
	var stood=g.pawn.is_on_floor()
	frames.sort()
	print("RUN ",zone," interior=",rooms.size()," street=",roads.size()," visible=",seen.size()," inside_seen=",inside_seen.size()," first=%.2f"%first," simultaneous=",peak_visible," chase=",peak," all_chasers=",chasing.size()," hp=",end_hp," alive=",not fell," doorstep=",arrived," entered=",entered," end=",end," seen=",seen.keys()," tracked=",chasing.keys())
	if frames:print("FRAMES ",zone," n=%d p50=%.2f p95=%.2f p99=%.2f worst=%.2f"%[frames.size(),frames[frames.size()/2],frames[int(frames.size()*.95)],frames[int(frames.size()*.99)],frames.back()])
	t.check(not rooms.is_empty() and not roads.is_empty(),"indoor and street threat within 45m "+zone)
	var population={"village":[1,1],"street":[4,8],"west":[4,6],"ward":[4,5],"garage":[3,4]}[zone]
	t.check([rooms.size(),roads.size()]==population,"known indoor and street population "+zone)
	print("ALERT ",gait," seconds=",initial," metres=",alert_gap," id=",first_agent," mode=",first_mode," contacts=",g.zone.steps.events-contacts_at_start)
	t.check(selected and g.zone.steps.events>contacts_at_start,"physical gait "+gait)
	if fell:t.check(last_hp>0 and initial>=0. and g.identity.style.life==life_id+1 and last_pos.distance_to(p)<35.,"observed lethal interception, excluded next life "+zone)
	if dash:t.check(ran and arrived and entered,"verified change of gait, physical approach and threshold crossing "+zone)
	if flank:t.check(entered and arrived and "watch_tea" in rooms,"sidewalk entry with same indoor roster "+zone)
	var flags=OS.get_cmdline_user_args()
	if flags.has("--survive"):t.check(not fell and end_hp>0 and entered and arrived,"survived approach and observation")
	if flags.has("--intercept"):t.check(fell and end_hp==0 and entered,"expected fatal interception after crossing, empty hands")
	if gait=="jog":
		t.check(not fell and entered and not inside_seen.is_empty() and peak>0,"first contact, entrance and interior threat "+zone)
	else:
		t.check((arrived and entered) or (initial>=0. and end_hp<80.),"door reached or attacked before entry "+gait)
	t.check((arrived or peak>0) and (stood or end_hp<=0) and absf(end.y)<1.,"door approach or real interception "+zone)
