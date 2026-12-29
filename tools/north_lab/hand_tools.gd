extends RefCounted

# A single model key drives both the shape in the room and the grip in motion.
# label, total length, kg, reach, damage, palm, thickness
const Sword=preload("res://hengdao.gd")
const TOOLS={
	Sword.MODEL:Sword.TOOL,
	"cleaver":["菜刀",.297,.51,1.32,46,Vector3(-.026,.060,0.),.027],
	"paring":["水果刀",.189,.095,1.12,26,Vector3(-.001,.050,0.),.021],
	"folding":["折叠刀",.204,.127,1.16,30,Vector3(-.002,.055,0.),.023],
	"hunter":["猎刀",.276,.29,1.34,39,Vector3(-.006,.065,0.),.03],
	"tool_baseball_bat":["棒球棒",.824,.89,1.71,47,Vector3(0.,.095,0.),.069],
	"lug":["拆轮扳手",.517,1.32,1.47,43,Vector3(-.0515,.085,0.),.041]
}
const BLADES=[Sword.MODEL,"cleaver","paring","folding","hunter","utility"]
const CLUBS=["tool_baseball_bat","lug"]
static func model(g,id)->String:
	if not id or not id in g.WORLD:return ""
	return g.WORLD[id][1]

static func height(key)->float:
	return TOOLS[key][1] if key=="tool_baseball_bat" else TOOLS[key][6]

# Lay knives on a broad face. The bat rests upright by the entry rack.
static func ground(z,parent,key,p,h):
	var n=Node3D.new()
	parent.add_child(n)
	n.position=p
	if key=="tool_baseball_bat":
		z.fit(key,n,Vector3.ZERO,h)
	else:
		n.rotation.y={Sword.MODEL:PI*.5,"paring":.92,"cleaver":-1.26,"hunter":.31,"folding":-.72,"lug":-.31}[key]
		var tool=z.fit(key,n,Vector3(0.,height(key)*.5,h*.5),h)
		tool.rotation.x=-PI*.5
	return n

# Imported props remain available to other scenes. The survival world
# registers its measured models before any of the same keys are fitted.
func build(z):
	var media=preload("res://galley_mesh.gd").new()
	media.prepare(z)
	preload("res://cutlery.gd").new().prepare_batch(z,media.cloth)
	preload("res://long_tools.gd").new().long_set(z,media.cloth)

static func club_pose(key,t,fp,guard,attacking,pitch):
	var bat=key=="tool_baseball_bat"
	var shaft=Vector3(.44,.81,.37).normalized() if bat else Vector3(.74,.61,.36).normalized()
	var handle=Vector3(-.238,1.271 if fp else 1.141,.351)
	var across=Vector3(.13,-.88,.43)
	var spacing=.137 if bat else .196
	if attacking:
		var phase=preload("res://axe_form.gd").swing(t)
		var weight=phase.x-phase.z
		var through=smoothstep(.331,.663,t)
		var yaw=lerpf(-1.05,.86,through) if bat else lerpf(-.38,.54,through)
		var rise=lerpf(.38,-.53,through) if bat else lerpf(1.09,-.59,through)
		# Lead with the hands. The shaft is still visible across the line
		# of sight at contact instead of vanishing behind the grip.
		var drive=sin(PI*through)
		yaw+=drive*(.396 if bat else .131)
		rise+=drive*(.256 if bat else .057)
		var travel=Vector3(sin(yaw)*cos(rise),sin(rise),cos(yaw)*cos(rise))
		var palm=Vector3(lerpf(-.237,.04,through),lerpf(1.436,1.193,through),.28+drive*.159)
		palm+=Vector3(-.121,.108,0.)*drive*(1. if bat else .55)
		var turn=clampf(-pitch,-.53,.66)*(.24 if fp else 1.)
		palm=Vector3.UP*1.41+(palm-Vector3.UP*1.41).rotated(Vector3.RIGHT,turn)
		handle=handle.lerp(palm,weight)
		shaft=shaft.slerp(travel.rotated(Vector3.RIGHT,turn),weight).normalized()
		across=across.lerp(Vector3(-.95,.2,-.23) if bat else Vector3(.19,-1.,-.4),weight)
	elif guard>0.:
		var high=smoothstep(0.,1.,guard)
		shaft=shaft.slerp(Vector3(.975,.168,.117).normalized(),high)
		handle=handle.lerp(Vector3(-.204,1.471 if fp else 1.386,.362),high)
		spacing=lerpf(spacing,.331 if bat else .259,high)
	return [shaft,across,handle,spacing]
