extends RefCounted
const Map=preload("res://port_layout.gd")
# Horizontal tracks in the actual building's entrance frame. Heights refer
# to the visible soffit/roof, not the origin of a collision slab.
# kind, house, inverted, contact height, from X, to X, local Z, floor Z
const POSTS={
	"span_dispensary":[5,Map.CLINIC,false,4.136,6.86,4.22,-.55,1.97],
	"span_market":[5,Map.SHOP,true,3.65,3.86,.22,-2.291,-2.27],
	"span_precinct":[5,Map.POLICE,true,4.06,-4.26,-1.18,-2.55,-2.53],
	"span_brigade":[5,Map.FIRE,false,4.528,-8.68,-5.19,-.56,2.14],
	"span_emergency":[5,Map.HOSPITAL,true,3.467,-2.55,-.41,1.105,2.41]
}
const STRIDE=.51
const WARNING=.713
const GRAVITY=16.7
const CENTER=.357
const FALL="坠扑"

static func point(row,second=false,landed=false):
	var h=.055 if landed else row[3]+(-CENTER if row[2] else CENTER)
	return Map.ORIGIN+Map.local_to_port(row[1],Vector3(row[5 if second else 4],h,row[7 if landed else 6]))

static func released(id,arena):
	return arena.saved.get("released",{}).has(id) or arena.saved.get("roam",{}).has(id) or arena.saved.get("cuts",{}).has(id)

static func valid(data):
	if not data.get("released",{}) is Dictionary:return false
	for id in data.get("released",{}):
		if id not in POSTS or not data.released[id] is bool or not data.released[id]:return false
	return true

# The planted half travels backwards at the speed of the roof crossing.
# A continuous return stroke lifts the opposite hand and heel together.
static func stride(p):
	if p<=.5:return .25-p
	var q=(p-.5)*2.
	return -.25-.5*q+q*q*(3.-2.*q)

static func pose(b,state,p,speed,dt):
	b.clock+=dt
	var warning=state=="rasp"
	var air=state=="leap"
	var press=smoothstep(.01,.52,p)*(1.-smoothstep(.8,1.,p)) if warning else .0
	var open=smoothstep(.04,.56,p)*(1.-smoothstep(.75,.99,p)) if air else .0
	var coil=smoothstep(.0,.22,p)*(1.-smoothstep(.31,.62,p)) if air else .0
	b.blend=move_toward(b.blend,clampf(speed/.414,.0,1.) if state=="cling" else .0,dt*8.)
	b.cycle=fposmod(b.cycle+dt*speed/STRIDE,1.)
	var wave=sin(TAU*b.cycle)*b.blend
	var h=.269+.0095*sin(b.clock*3.449)+.034*wave-.097*press+.044*open
	var lean=85.-3.2*wave+4.*press-17.*open
	var g=b.gait
	g.body(h,lean,wave*6.13,wave*5.3)
	var hip=g.pose("pelvis")
	hip.origin.z+=-.179+.087*press-.12*coil
	hip.basis=Basis(Vector3.RIGHT,deg_to_rad(51.-24.*coil))*hip.basis
	b.sk.set_bone_global_pose(g.bones.pelvis,hip)
	for name_ in ["spine_01","spine_02","spine_03"]:
		var phase=1. if name_=="spine_01" else -.62
		g.place(name_,Basis(Vector3.RIGHT,deg_to_rad(lean))*Basis(Vector3.UP,deg_to_rad(phase*wave*7.)))
	var tilt=b.span_gaze.x
	g.place("neck_01",Basis(Vector3.RIGHT,deg_to_rad(34.+.35*(tilt-18.)+4.*open-6.*press)))
	g.place("head",Basis(Vector3.UP,b.span_gaze.y+.21*sin(b.clock*2.36)*b.blend)*Basis(Vector3.RIGHT,deg_to_rad(tilt+4.*wave-6.*press)))
	for s in ["_r","_l"]:
		var side=1. if s=="_l" else -1.
		var a=fposmod(b.cycle+(.5 if side<0. else .0),1.)
		var f=fposmod(a+.5,1.)
		var raise=b.blend*maxf(.0,-sin(a*TAU))
		var heel=b.blend*maxf(.0,-sin(f*TAU))
		var drift=b.span_axis*STRIDE*b.blend
		var foot=drift*stride(f)+Vector3(side*(.467+.049*heel-.148*open),.089+.082*heel+.171*coil+.14*open,-.537-.178*open+.134*coil)
		b.two_bones("thigh"+s,"calf"+s,"foot"+s,foot,Vector3(side*1.1,.688,.14))
		var twist=Basis(Vector3.UP,side*1.17)*Basis(Vector3.RIGHT,-.18*heel+.68*open)
		g.place("foot"+s,twist);g.place("ball"+s,twist)
		var lead=drift*stride(a)+Vector3(side*(.411+.03*raise-.184*open-.02*press),preload("res://fever_hands.gd").support(b,side)+.124*raise+.216*coil+.128*open,.562+.197*open-.097*coil)
		b.two_bones("upperarm"+s,"lowerarm"+s,"hand"+s,lead,Vector3(side,.121,-.47))
		b.palm(s,side,.18*raise-.268*open,side*(.31+wave*.11))

# Lunge, brace, rise. Capture the existing end pose once, on impact only.
# Interpolate in the joint's local frame to preserve both bone lengths and
# the continuity of the live/hit model as the ordinary crawl takes over.
class Brace:
	const LENGTH=.262
	var elapsed=.0
	const CORE=["pelvis","spine_01","spine_02","spine_03","neck_01","head"]
	const CONTACTS=["hand_l","hand_r","foot_l","foot_r","ball_l","ball_r"]
	var source=[]
	var pads={}

	func _init(b):
		for bone in CORE:source.append(b.sk.get_bone_pose(b.gait.bones[bone]))
		for key in CONTACTS:pads[key]=b.gait.pose(key)

	func bend(b,dt):
		elapsed+=dt
		if elapsed>=LENGTH:return true
		var x=smoothstep(.0,LENGTH,elapsed)
		var weight=sin(PI*x)
		var g=b.gait
		var joints={}
		for key in CONTACTS:joints[key]=pads[key].interpolate_with(g.pose(key),x)
		for i in source.size():
			var index=g.bones[CORE[i]]
			var pose=source[i].interpolate_with(b.sk.get_bone_pose(index),x)
			if i==0:pose.origin.y-=.026*weight
			b.sk.set_bone_pose(index,pose)
		# Local rotations alone cut across the ground at the wrists.
		# Re-solve elbows and knees to the interpolated support points.
		for s in ["_l","_r"]:
			var side=1. if s=="_l" else -1.
			var wrist=joints["hand"+s].origin+Vector3.UP*.009*weight
			var ankle=joints["foot"+s].origin+Vector3.UP*.046*weight
			b.two_bones("upperarm"+s,"lowerarm"+s,"hand"+s,wrist,Vector3(side*(1.-.38*x),.121-.304*x,-.47-.47*x))
			b.two_bones("thigh"+s,"calf"+s,"foot"+s,ankle,Vector3(side*(1.1-.52*x),.688-.628*x,.14+.86*x))
			for part in ["hand","foot","ball"]:
				var key=part+s
				g.place(key,joints[key].basis*g.rest[key].basis.inverse())
		return false
