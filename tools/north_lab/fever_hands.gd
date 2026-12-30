extends RefCounted
# The medical, street and worker meshes share their wrists and the same
# three finger chains per side. The pivots below are in the palm frame,
# not the orientation of any particular exported forearm.
const CHAINS=["ring","pinky","thumb"]
const LINES=[
	[Vector3(-22.,1.,81.),Vector3(-22.,0.,116.),Vector3(-22.,0.,139.)],
	[Vector3(16.,1.,78.),Vector3(16.,0.,116.),Vector3(16.,0.,137.)],
	[Vector3(-32.,-6.,24.),Vector3(-55.,-15.,53.),Vector3(-65.,-23.,78.)]
]
const STEPS=24

static func curl(chain,joint,t):
	# When a palm carries weight, the fingertips flatten along the floor.
	if t<.0:
		var rest=curl(chain,joint,.0)
		var flat=Basis(Vector3.RIGHT,-.103 if chain==2 and joint==0 else .0 if chain==2 else [.225,.046,-.187][joint])
		return rest.slerp(flat,-t)
	if chain==2:
		# Sweep across the FIRST knuckles, never under the fingertips.
		# Delay opposition until the fingertips clear the thumb.
		var across=[.096,-.431,-.055][joint]*t
		var roll=[.132,.94,.41][joint]*pow(t,3.3)
		var dip=[.548,.248,-.15][joint]*t
		return Basis(Vector3.BACK,across)*Basis(Vector3.UP,roll)*Basis(Vector3.RIGHT,dip)
	var offset=.048 if chain==1 else .0
	var f=lerpf([.131,.412,.463][joint],[1.199,1.521,.942][joint],t)
	var turn=(.052 if chain==0 else -.096)*t if joint==0 else .0
	return Basis(Vector3.UP,turn)*Basis(Vector3.RIGHT,f+offset*t)

static func bind(b,side,enlarged):
	var suffix="_l" if side>0. else "_r"
	var f=Vector3(side*.835,-.508,.211).normalized()
	var up=Vector3(side*.52,.854,-.002).normalized()
	var plane=Basis(up.cross(f)*side,up,f).orthonormalized()
	var origin=b.gait.rest["hand"+suffix].origin
	var hand=Transform3D(plane,origin)
	var scale=.001*(1.342 if enlarged else .907 if b.fit.female else 1.)
	var joints=PackedInt32Array()
	var poses=[]
	for i in 2*STEPS+1:poses.append([])
	for chain in 3:
		for j in 3:
			var key=CHAINS[chain]+"_0"+str(j+1)+suffix
			var index=b.gait.bones[key]
			joints.append(index)
			var parent=b.sk.get_bone_parent(index)
			var prev=b.sk.get_bone_global_rest(parent).affine_inverse()*hand
			var end=hand.affine_inverse()*b.gait.rest[key]
			var pin=LINES[chain][j]*scale
			for i in 2*STEPS+1:
				var rotation=curl(chain,j,(i-STEPS)/float(STEPS))
				var around=Transform3D(rotation,pin-rotation*pin)
				poses[i].append(prev*around*end)
	return [joints,poses]

static func action(b,state,p,side,large):
	if b.low or b.kind>=4:
		if state=="dead" and b.combat and b.combat.bridging():return smoothstep(.035,.74,p)-1.
		if state=="leap":return -1.+1.29*sin(PI*p)
		if state=="strike" and b.attack=="攫踝" and b.combat and side==b.combat.hand:
			return -1.+1.42*smoothstep(.385,.625,p)*(1.-smoothstep(.67,.93,p))
		return -1.
	if state=="dead" or state=="down":return .0
	var close=(.287 if large else .182)+.041*sin(b.clock*4.+side)
	if state=="stagger":return close*(1.-smoothstep(.0,.31,p))
	if state=="strike" and b.combat:
		if large and b.combat.Anvil.heavy(b.attack):
			return lerpf(close,1.,smoothstep(.03,.255,p)*(1.-smoothstep(.758,.992,p)))
		var lead=side==b.combat.hand
		var second=not lead and b.attack=="连挠"
		if lead or second or b.attack in ["撕咬","推撞","重击","下砸"]:
			var u=clampf((p-.397)*1.263,.0,1.) if second else p
			if b.attack in ["重击","下砸","侧抡"]:
				return lerpf(close,.797,smoothstep(.11,.39,u)*(1.-smoothstep(.67,.956,u)))
			var open=lerpf(close,.011,smoothstep(.034,.32,u))
			var grab=.164 if b.attack=="推撞" else .437
			open=lerpf(open,grab,smoothstep(.454,.661,u))
			return lerpf(open,close,smoothstep(.689,1.,u))
	return close

static func support(b,side):
	return .031*(1.342 if side>0. and b.fit.suit=="anvil" else .907 if b.fit.female else 1.)

static func pose(b,state,p):
	# The table is shared by the entire cast for each hand size. A distant
	# actor only changes between the nearest two silhouettes.
	for side in [-1.,1.]:
		if b.cuts&(2 if side>0. else 1):continue
		var large=side>0. and b.fit.suit=="anvil"
		var id="left_heavy" if large else "left" if side>0. else "right"
		var table=b.fit.book.get_or_add("hands",{})
		if not table.has(id):table[id]=bind(b,side,large)
		var data=table[id]
		var t=clampf(1.+action(b,state,p,side,large),.0,2.)*STEPS
		var lo=roundi(t) if b.fit.tier>0 else floori(t)
		var ratio=.0 if b.fit.tier>0 else t-lo
		var frames=data[1]
		for j in data[0].size():
			var tr=frames[lo][j]
			if ratio>.001 and lo<2*STEPS:tr=tr.interpolate_with(frames[lo+1][j],ratio)
			b.sk.set_bone_pose(data[0][j],tr)
