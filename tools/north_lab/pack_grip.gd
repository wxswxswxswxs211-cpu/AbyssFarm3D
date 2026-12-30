extends RefCounted
# Fit the load in skeleton space. The same rigid transform drives both
# the shadow-casting prop and the view copy, with different framing.
const Fit=preload("res://hand_contacts.gd")
const Cradle=preload("res://cradle_fit.gd")
const TINS=["tin0","tin3","tin6"]
const SKEWERS=["spit","supper"]
const NARROW=["nw_boost","nw_meter","quiet_e","quiet_a","quiet_b","a_mag","b_mag","e_mag","scissors","lighter","flip","quiet_patrol","quiet_armory","quiet_field"]
const TURN=["motor_wheel","motor_rad"]
const BOTTLES=["nw_filter","nw_vita","nw_iodine","nw_pouch","glass","pet","flask","soda","soda_pine","PillBottle_Gdt"]
const BUNDLE=["venison","plugs","boot","reservoir","jug_1","jug_2","mitts"]
# Contact bands in metres at the load-bearing part of each object.
# Rounded and recessed edges are inset from the outermost AABB. The
# palm solve leaves 8 mm from an indicated plane to the fingertip pad.
const CRADLE_INSET={
	"chart":.008,"MedKit_Gdt":.007,"carrier":.011,"battery":.006,
	"motor_rad":.016,"motor_wheel":.015,"plugs":.007,
	"fold_blue":.012,"fold_green":.012,"fold_red":.011,"fold_pants":.004,
	"boots":.0115,"sneakers":.010,"wraps":.010,"mitts":.020,
	"venison":.014,"GasMask":.0145,"watchcap":.010,"ruck":.005,
	"jug_1":.005,"jug_2":.006,"bike_case":.0165
}
const CARTONS=["nw_tabs","a_box","e_box","b_box","ammo9","buck12","bird12","slug12","patch_case"]
const ORCHARD=["apple","pear","prune","plum"]
const FORWARD=Vector3.BACK
const UP=Vector3.UP
const RIGHT=Vector3.RIGHT
var pair=false
var side=-1
var large_round=false
var reach_error=0.
var anchor=Vector3.ZERO
var axis=UP
var lift=0.

static func ordinary(g):
	return not g.active.is_empty() and g.guns.equipped<0 and not (g.play.blade() or g.play.long_item())

static func mark(g,prop,subject):
	# A wheel or a crate in the hands may be a different scale from
	# its world pickup. Measure this actual instance exactly once.
	prop.set_meta("hand_box",g.zone.bounds(subject))

static func in_use(g):
	return g.held!=null or (g.lock=="" and ordinary(g))

static func blend(t,start,up,down,stop):
	return smoothstep(start,up,t)*(1.-smoothstep(down,stop,t))

# The opener's origin is the wheel. Its cutting edge follows the rim,
# while the grip 95 mm down the handles travels with the player's wrist.
static func handle(seconds:float,swing:float)->Transform3D:
	var snap=smoothstep(.16,.41,seconds)*(1.-smoothstep(1.58,1.93,seconds))
	var pivot=Basis(UP,swing*.67)
	var turn=Basis(UP,PI+swing*.33)*Basis(FORWARD,.15-.23*snap)
	return Transform3D(pivot*turn,pivot*Vector3(-.060,.099,-.006)+Vector3(-.031,.069,-.027)*(1.-snap))

# The cylindrical axis is always the vessel's up vector.
# A wide tin sits on the ball of the thumb, not around the knuckles.
const Shapes=preload("res://grasp_shapes.gd")
const RADIUS={
	"tin0":61.,"tin3":61.,"tin6":61.,"supper":20.,"spit":20.,
	"pet":42.,"glass":39.,"soda":32.,"soda_pine":32.,"Flashlight":26.
}
var section=[]
var clearance=.0

func seat(rig,sk,s,centre,along,normal,assist=false):
	var forward=normal.slide(along).normalized()
	if forward.is_zero_approx():forward=rig.perpendicular(along)
	var grip=Fit.section(Fit.HELD,"open_can",Shapes.SHAPES.thin) if assist else section
	var wrist=rig.digits.select(s,grip)
	if not assist:wrist.x-=clearance*s
	var pose=Fit.settle(Cradle.aim_axes(along,forward),grip,s)
	var goal=centre-pose*wrist
	return [goal,rig.reach_shift(sk,s,goal),pose]

func fix(rig,sk,s,target,nudge):
	var aim=target[0]+nudge
	var result=rig.wrist(sk,s,aim)
	Cradle.orient(sk,s,target[2])
	return result.origin.distance_to(aim)

func fit_load(key,radius,depth,wide):
	var shape=Shapes.SHAPES
	if key in RADIUS:return Shapes.round_grip(RADIUS[key])
	if key=="flask":return shape.bottle
	if key in ORCHARD:return Shapes.round_grip(clampf(radius,20.,52.))
	if key in ["lighter","flip"]:return shape.lamp
	if key in ["opener","scissors"]:return shape.thin
	if key.begins_with("quiet_") or key=="PillBottle_Gdt":return Shapes.round_grip(radius)
	if not wide and radius<15.:return shape.thin
	if key in ["m_drum","m_vaiga","m_link","m_belt"]:return shape.largebox
	if key=="m_bizon":return shape.cell
	if key in CARTONS or key.begins_with("carton_"):return shape.block
	if depth>.059:return shape.block
	if depth>.036:return shape.mag
	return shape.clip if wide else shape.small

func prepare(g,display,fp,shoulder,box,transient):
	var id=g.carry if transient else g.active
	var key=g.WORLD[id][1]
	var size:Vector3=box.size
	var action=g.lock if transient else ""
	var phase=clampf(g.elapsed/g.anim.get_animation(action).length,0.,1.) if transient else 0.
	var view=display or g.portrait
	var look=blend(phase,.015,.285,.69,.996) if action=="present" else 0.
	var roll=look*(.29-.58*smoothstep(.27,.69,phase))
	var low=0 if (display or fp) else g.play.stance
	var rotation=Basis.IDENTITY
	var normal=FORWARD
	var along=UP
	var spine=(key in ["mag9","a_mag","b_mag","e_mag"] or key.begins_with("m_")) and key not in ["m_drum","m_vaiga","m_belt","m_link","m_bizon"]
	var is_tin=key in TINS
	var is_skewer=key in SKEWERS
	large_round=is_tin
	var is_open=action=="open_can"
	var broad=key in BUNDLE or maxf(size.x,size.z)>.212 or size.y>.31
	pair=broad and not is_skewer
	side=1 if is_open else -1
	var centre=shoulder+Vector3(-.187 if fp else -.145,-.064 if fp else -.145,.415 if fp else .389)
	if view:centre=shoulder+Vector3(-.114,-.141,.373)
	if low==2:centre=shoulder+Vector3(-.187,.022,.414)
	var radial=.5*size.x
	var depth=clampf(radial,.011,.066)
	var plane=box.get_center()
	clearance=.0
	var palm=Vector3.ZERO
	var left=Vector3.ZERO
	var support_dir=FORWARD
	var left_axis=UP
	var wide=radial>.032
	lift=0.
	if pair:
		if key in TURN:rotation=Basis(UP,PI*.5)
		var riding=key in preload("res://riding_kit.gd").KEY
		var protection=key in preload("res://guard_shelf.gd").KEY
		var vest=key in preload("res://guard_vest.gd").MODELS
		if protection or riding or key in preload("res://tailor_mesh.gd").STOCK:rotation=Basis(UP,PI)
		if key=="logpiece":rotation=Basis(FORWARD,-PI*.5)
		size=(rotation*size).abs()
		var half=clampf(size.x*.5,.066,.237)-float(CRADLE_INSET.get(key,.0))
		# The hose is off centre and bends away from the canister.
		# Seat both hands on the tank, including in the reflected pose.
		if key=="reservoir":
			plane.x=0.
			half=.090
		elif key in ["motor_block","v6","v8","v12"]:
			plane.x=0.
			half=.136 if key=="v12" else .1375 if key=="motor_block" else .140
		var footing=clampf(size.z*.5,.052,.208)
		if key=="ruck":footing=.119 # hands reach the side pouches, clear of the straps
		centre=shoulder+Vector3(.0,-.077 if fp else -.171,.387+minf(.096,footing*.53))
		centre.y-=size.y*(.41 if fp else .21)
		if low==2:centre.y=maxf(centre.y,.05+.5*size.y)
		var pitch=-.54 if key=="chart" else -.325 if riding or key.begins_with("fold_") else .296 if key in ["GasMask","watchcap","ruck"] else -.08 if key in ["boots","sneakers","wraps","mitts"] else 0.
		if protection:
			pitch=.232 if vest else .281
			if fp:centre+=Vector3(.0,-.052 if vest else .014,.044)
		pitch-=look*(.33 if size.y<.18 else .151)
		# Keep wide rigid objects outside the forearm through peak rotation.
		# One smooth arc is shared by the camera and both mirrored arms.
		var swivel=.285*look+.436*roll if protection else roll*.62
		var frame=Basis(RIGHT,pitch)*Basis(UP,swivel)
		centre+=Vector3(.0,.048,.024)*look
		if fp and (riding or key in preload("res://tailor_mesh.gd").STOCK):
			centre.y+=look*(.114 if key=="ruck" else .063 if size.y>.13 else .036)
		if key=="logpiece":frame=frame*Basis(UP,.309*look)
		if protection:
			if fp:centre.y+=look*(.061 if vest else .091)
		rotation=frame*rotation
		var rest=Vector3(half-.001,-size.y*.144,-maxf(0.,footing-.028))
		# The mask has a narrow filter below the face seal. Cup the
		# outer cheek seals rather than gripping empty space beside it.
		if protection:
			# Rotate the label towards the carrier. The hands land on
			# the waist sash or ear line, clear of the chest pouch and peak.
			rest=Vector3(.219,-.123,-.021) if vest else Vector3(.5*size.x-.012,-.012,.0)
			if key=="ng_steel":rest.x-=.0135
			if key=="ng_fire":rest+=Vector3(-.0235,.064,-.029)
			if key=="ng_riot":rest+=Vector3(-.004,.025,.016)
			if key=="ng_cross":rest+=Vector3(.0,.009,.032)
		if key=="GasMask":rest+=Vector3(0.,.070,.100)
		palm=frame*Vector3(-rest.x,rest.y,rest.z)
		left=frame*rest
		along=frame.y;left_axis=along
		normal=frame.z;support_dir=normal
		section=Shapes.SHAPES.flat
		clearance=.0065
		wide=true
	elif is_skewer:
		# Approach the mouth from the side. This keeps the full stick
		# outside the cheek instead of aiming the point at the eye.
		lift=blend(phase,.014,.325,.626,.97) if action=="snack" else 0.
		var lateral=Vector3(.84,.34,.42).normalized()
		along=lateral.slerp(Vector3(.94,.221,-.213).normalized(),lift)
		var edge=UP.slide(along).normalized()
		rotation=Basis(edge,along,edge.cross(along))
		depth=.022
		normal=FORWARD.lerp(UP,.58*lift)
		section=Shapes.round_grip(RADIUS[key])
		plane.y=.659
		var mouth=Vector3(-.065,1.407,.058) if fp else shoulder+Vector3(-.047,.155,.239)
		centre=centre.lerp(mouth-along*.245,lift)
		wide=true
	else:
		var pad=.5*size.y
		var tilt=.0
		var yaw=.0
		if key in ORCHARD:
			wide=true
			depth=radial+.002
		elif spine or key.begins_with("m_"):
			# Loose magazines use their side panels. Keep the long spines
			# out of the sleeve and make space for a drum or belt case.
			wide=true
			if spine:
				# The pickup lies on its side. Present the broad face
				# and lift the feed lip clear of the forearm.
				rotation=Basis(RIGHT,-PI*.5)
				along=rotation.z
				var narrow=key in ["mag9","m_colt","m_fnx","m_pm","m_mk","m_p1","m_sport","m_ump","m_uzi","m_rak"]
				depth=radial+(.0026 if key=="m_mk" else .006 if narrow else .012 if key in ["m_mp","m_scorp"] else .017)
			elif key in ["m_belt","m_link"]:depth=radial+.039
			elif key=="m_bizon":depth=radial+.004
			else:depth=radial+.047
		elif key in CARTONS or (key.begins_with("carton_") and key!="carton_quarrel"):
			depth=radial+.010
		elif key=="gauze":
			# Grip the thin edge of the backing card, with the three
			# rolls facing the player. The long axis lies across the palm.
			rotation=Basis(RIGHT,-PI*.5)
			along=rotation.z
			depth=radial+.006
		elif key=="opener":
			rotation=Basis(FORWARD,1.14)*Basis(UP,PI)
			along=-rotation.x
			plane.x+=.031
			depth=.014;wide=false
		elif key=="Flashlight":
			rotation=Basis(UP,.165)*Basis(RIGHT,1.39)
			plane.y-=.036
			depth-=.0015
			centre.y+=.024
			along=-rotation.y
		elif key in NARROW:
			plane.y=box.position.y+size.y*(.287 if key=="scissors" else .412)
			rotation=Basis(FORWARD,-.136)
			along=rotation.y
			depth=.014
			wide=false
			if key.begins_with("quiet_"):
				wide=true
				depth=radial
			elif key in ["lighter","flip"]:
				# The open lid is part of the silhouette, not the handle.
				# Keep the lighter wheel above the thumb even with a glove.
				plane=box.get_center()
				plane.y=box.position.y+size.y*(.327 if key=="flip" else .39)
				depth=.022 if key=="flip" else .026
		elif key in BOTTLES:
			centre.y-=.025
			plane.y=box.position.y+size.y*(.60 if size.y>.20 else .47)
			if key=="flask":depth=.066
			if key=="nw_pouch":
				plane.y=box.position.y+size.y*.47
				depth=.074
			pad=box.end.y-plane.y
		if key in ["nw_pad","nw_compass","nw_char","nw_tabs"]:
			plane.y=box.position.y+size.y*(.304 if key=="nw_compass" else .293)
			depth=radial+.004
			wide=true
		if action in ["drink","eat","snack"]:
			lift=blend(phase,.025,.308,.697,.986)
			var sip=action=="drink"
			var nibble=action=="snack"
			var inclination=1.78 if sip else 1.14 if not nibble else .45
			tilt=-(inclination+.052*sin(phase*PI*6.))*lift
			yaw=.26*lift
			rotation=Basis(UP,yaw)*Basis(RIGHT,tilt)
			along=rotation.y
			var mouth=Vector3(-.065,1.399,.056) if fp else shoulder+Vector3(-.019,.160,.22)
			if not fp:
				var h=g.rig.get_bone_global_pose(g.rig.find_bone("head"))
				var rest=g.rig.get_bone_global_rest(g.rig.find_bone("head"))
				mouth=h*(rest.basis.inverse()*Vector3(-.012,.028,.127))
			if nibble:mouth+=Vector3(-.01,-.018,.023)
			centre=centre.lerp(mouth-along*pad,lift)
		elif is_open:
			lift=blend(phase,.015,.222,.764,.985)
			centre=shoulder+Vector3(.029,-.076 if fp else -.135,.401)
			centre.y+=.021*lift
			pair=true
			# Left palm supports the can. Right hand turns the handle.
			var opener=g.opener_frame
			left=opener*Vector3(.095,0.,0.)-plane
			left_axis=-opener.basis.x
			support_dir=(UP+.58*FORWARD).normalized()
		elif action=="fill":
			lift=blend(phase,.012,.24,.793,.975)
			var under=shoulder+Vector3(-.116,-.231,.404)
			if fp:under.y=1.283
			centre=centre.lerp(under,lift)
		if look>0.:
			rotation=Basis(UP,roll)*Basis(FORWARD,-.28*look)*rotation
			along=rotation.y
			if key=="opener":along=-rotation.x
			elif key=="Flashlight":along=-rotation.y
			elif key=="gauze" or spine:along=rotation.z
			centre+=Vector3(.064,.044,.023)*look
		if key.begins_with("nw_"):
			# Face printing toward the player. The needle turns in its own
			# pivot plane, independent from the animation of the wrist.
			var small=key in ["nw_meter","nw_compass","nw_char","nw_pad","nw_iodine","nw_vita","nw_tabs","nw_boost"]
			if action in ["","present"]:
				if fp:
					centre+=Vector3(.031,.017,-.034) if small else Vector3(0.,.046,.044)
					centre+=Vector3(-.006,.075,-.158)*look if small else Vector3(-.014,.014,.025)*look
				if key=="nw_meter":
					# The LCD reads along +Y. Support the cap end with
					# the display to the inside of the thumb.
					plane.y=box.position.y+size.y*.836
					rotation=Basis(FORWARD,1.188+.23*look)
					centre+=Vector3(-.027,.067,.0)
					depth=.013
				elif key=="nw_compass":
					rotation=Basis(RIGHT,.118-.148*look)
					centre+=Vector3(.064,.041,.0)+Vector3(-.042,-.027,-.059)*look
					depth=.051
				elif key=="nw_boost":
					plane.y=box.position.y+size.y*.262
					rotation=Basis(FORWARD,-.23)
					depth=.014
				elif key in ["nw_filter","nw_vita","nw_iodine"]:
					plane.y=box.position.y+size.y*.347
					depth=radial+.009
					wide=true
				elif key=="nw_pouch":
					plane.y=box.position.y+size.y*.39
					depth=.082
			rotation=rotation*Basis(UP,PI)
			along=rotation.y
		elif key in ["sewing_case","cleaning_case"]:
			# Show the tools and thread, keeping the hinge below the item.
			rotation=rotation*Basis(UP,PI)
			along=rotation.y
			if fp:
				centre+=Vector3(.021,-.013,-.021)
				centre+=Vector3(-.015,-.019,-.096)*look
		if is_tin and not is_open:
			plane.y-=.011
			depth+=.0045
		# Roll the wrist under a horizontal vessel during a sip.
		# Follow the item's face as the player turns it. Using camera
		# forward here rotates the corner of a carton into the palm.
		normal=Basis(UP,roll)*FORWARD if look>0. and not is_tin else FORWARD.lerp(UP,clampf(-tilt/1.54,.0,1.))
		if key=="Flashlight":
			normal=UP
			wide=true
		section=fit_load(key,radial*1000.,depth,wide)
		if key not in RADIUS and key not in ORCHARD and key not in ["flask","lighter","flip","opener","scissors"] and not key.begins_with("quiet_"):
			clearance=depth+.018-section[0].x*.001
	if key in Fit.LOOSE and not pair and key not in Cradle.TYPE:
		section=Fit.section(Fit.HELD,key,section)
		clearance=0.
		normal=-rotation.y if spine else rotation.z
		if key in ["m_drum","m_vaiga","m_belt","m_link"]:plane.z-=.035
	if key in Cradle.TYPE:plane=Cradle.seat(key,plane,size,box)
	anchor=plane
	axis=along
	return {
		"centre":centre,"basis":rotation,"palm":palm,"forward":normal,"depth":depth,
		"wide":wide,"other":left,"other_axis":left_axis,"other_dir":support_dir,"opening":is_open
	}

func serve(rig,sk,pose,shoulder,key,centre):
	var cut=Cradle.TYPE[key]
	# Keep the line through the thumb and back of the palm rigid in
	# model space. Move the item with the wrist if the arm reaches its
	# extension limit. HandedPose reflects the complete solution last.
	var grip=Cradle.aim_axes(pose.basis.y,-pose.basis.z)
	var shape=Shapes.SHAPES
	var grip_form=[[],shape.thin,shape.light,shape.cup,shape.lime,shape.page,shape.gear][cut]
	grip_form=Fit.section(Fit.HELD,key,grip_form)
	grip=Fit.settle(grip,grip_form,-1)
	var wrist=centre-grip*rig.digits.select(-1,grip_form)
	var nudge=rig.reach_shift(sk,-1,wrist)
	var reached=rig.wrist(sk,-1,wrist+nudge)
	Cradle.orient(sk,-1,grip)
	rig.primary_error=reached.origin.distance_to(wrist+nudge)
	rig.support_error=0.
	if rig.first_person:
		rig.wrist(sk,1,shoulder+Vector3(.309,-.404,.076))
	rig.last_right=centre+nudge
	rig.last_left=sk.get_bone_global_pose(sk.find_bone("hand_l")).origin
	return nudge

func hold_folded(rig,sk,pose,centre,size,thin):
	# Express the two grips in the same horizontal frame as the
	# parcel. Mirroring operates on the completed pose, as with tools.
	var sideways=-pose.basis.x
	var up=pose.basis.y
	var forward=-pose.basis.z
	# The same wrist-space sections drive the player's skin in all
	# three views. Extend the fingers under the load, arc the thumb
	# round the near corner and keep the distal joints slightly bent.
	var brace=[Vector3(17.,5.,74.),Vector3(81.,62.,17.) if thin else Vector3(99.,79.,39.),Vector3(9.,4.,-1.),
		Vector3(3.,6.,3.),Vector3(4.,4.,3.),Vector3(6.,5.,2.),Vector3(9.,6.,4.)]
	for hand in [-1,1]:rig.digits.select(hand,brace)
	# A single fold of leather flattens more readily than the padded
	# knee or shoulder. Ease the wrists in on the narrower section.
	var padding=smoothstep(.086,.103,size.y)
	var under=centre-up*(size.y*.464+(.0205 if thin else lerpf(.017,.0205,padding)))-forward*(size.z*(.207 if thin else .262))
	var reach=size.x*.5+(.040 if thin else lerpf(.044,.049,padding))
	var a=under-sideways*reach
	var b=under+sideways*reach
	var shift=Vector3.ZERO
	for i in 3:
		shift+=rig.reach_shift(sk,-1,a+shift)
		shift+=rig.reach_shift(sk,1,b+shift)
	a+=shift
	b+=shift
	rig.primary_error=rig.wrist(sk,-1,a).origin.distance_to(a)
	rig.support_error=rig.wrist(sk,1,b).origin.distance_to(b)
	Cradle.orient(sk,-1,Cradle.aim_axes(forward,sideways))
	Cradle.orient(sk,1,Cradle.aim_axes(forward,-sideways))
	rig.last_right=a+sideways*.069
	rig.last_left=b-sideways*.069
	return shift

func solve(rig,sk,prop,transient):
	if not prop.has_meta("hand_box"):return
	var fp=rig.first_person
	var g=rig.game
	var shoulder=(sk.get_bone_global_pose(sk.find_bone("upperarm_r")).origin+sk.get_bone_global_pose(sk.find_bone("upperarm_l")).origin)*.5
	var pose=prepare(g,rig.display,fp,shoulder,prop.get_meta("hand_box"),transient)
	var centre:Vector3=pose.centre
	if not rig.display and not transient and g.toss.bearing():centre+=g.toss.gesture()*(.61 if pair else 1.)
	var id=g.carry if transient else g.active
	var key=g.WORLD[id][1]
	var folded=key in preload("res://riding_kit.gd").KEY
	if key in Cradle.TYPE or folded:
		var delta=hold_folded(rig,sk,pose,centre,prop.get_meta("hand_box").size,g.WORLD[id][3]<.08) if folded else serve(rig,sk,pose,shoulder,key,centre)
		rig.last_model=Transform3D(pose.basis,centre+delta-pose.basis*anchor)
		reach_error=rig.primary_error
		var grip=sk.get_bone_global_pose(sk.find_bone("hand_r"))
		prop.transform=rig.last_model if fp or transient else grip.affine_inverse()*rig.last_model
		return
	var main:Vector3=centre+pose.palm
	var second:Vector3=centre+pose.other
	var a=seat(rig,sk,side,main,axis,pose.forward)
	var b
	var nudge:Vector3=a[1]
	if pair:
		b=seat(rig,sk,-side,second,pose.other_axis,pose.other_dir,pose.opening)
		for j in 2:
			nudge+=rig.reach_shift(sk,-side,b[0]+nudge)
			nudge+=rig.reach_shift(sk,side,a[0]+nudge)
	main+=nudge;second+=nudge
	rig.primary_error=fix(rig,sk,side,a,nudge)
	rig.support_error=0.
	if pair:
		rig.support_error=fix(rig,sk,-side,b,nudge)
	elif fp and g.lock!="fill":
		# A second hand from a transient two-handed clip should not hang
		# in front of the lens after switching back to a small item.
		rig.wrist(sk,1,shoulder+Vector3(.309,-.404,.076))
	rig.last_right=main if side<0 else second
	rig.last_left=second if side<0 else main
	var rotation:Basis=pose.basis
	rig.last_model=Transform3D(rotation,centre+nudge-rotation*anchor)
	reach_error=maxf(rig.primary_error,rig.support_error)
	var frame=sk.get_bone_global_pose(sk.find_bone("hand_r"))
	prop.transform=rig.last_model if fp or transient else frame.affine_inverse()*rig.last_model
