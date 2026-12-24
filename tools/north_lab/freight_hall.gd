extends RefCounted

# North entrance faces -Z. The through-aisle is free between the two doors.
const LOOT_A=Vector3(14.45,.966,157.53)
const LOOT_B=Vector3(23.95,.816,159.30)
const WALL="c1b9a0"
const JADE="51746d"
const TRIM="364a46"
const OXIDE="864132"
const WOOD="885739"
const IRON="413c36"
const SNOW="d0d4cc"
const LIGHT="ffda96"
const PANE="d4b587"
var zone
var parts={}
var shell:Node3D

static func build(z):
	var hall=new()
	hall.zone=z
	hall.shell=Node3D.new()
	hall.shell.name="FreightHall"
	z.add_child(hall.shell)
	hall.frame()
	hall.porch()
	hall.tickets()
	hall.luggage()
	hall.waiting()
	hall.bake()

func piece(x,y,s,w,h,d,col,tile="steel",rx=0.,rz=0.):
	var mat=zone.surf(col,tile,col==LIGHT or col==PANE)
	if col==PANE:mat.emission_energy_multiplier=.49
	if not parts.has(mat):parts[mat]=[]
	var basis=Basis.from_euler(Vector3(rx,0,rz))*Basis.from_scale(Vector3(w,h,d))
	parts[mat].append(Transform3D(basis,Vector3(x,y,s)))

func solid(x,y,s,w,h,d,kind="stone"):
	zone.collide(shell,Vector3(x,y,s),Vector3(w,h,d)).set_meta("surface",kind)

func bake():
	var cube=BoxMesh.new()
	for mat in parts:
		var group=MultiMesh.new()
		group.transform_format=MultiMesh.TRANSFORM_3D
		group.mesh=cube
		group.instance_count=parts[mat].size()
		for i in group.instance_count:group.set_instance_transform(i,parts[mat][i])
		var node=MultiMeshInstance3D.new()
		node.multimesh=group
		node.material_override=mat
		node.visibility_range_end=122.
		if mat.emission_enabled:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shell.add_child(node)

func sign_text(text,x,y,s,sz,rot=0.,color="efe4bf"):
	var label=Label3D.new()
	label.font=preload("res://pixel.gd").face()
	label.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	label.text=text
	label.font_size=24
	label.pixel_size=sz/24.
	label.modulate=Color(color)
	label.outline_size=0
	label.alpha_cut=Label3D.ALPHA_CUT_DISCARD
	label.rotation.y=rot
	label.position=Vector3(x,y,s)
	label.visibility_range_end=88. if sz>.3 else 33.
	shell.add_child(label)

func wall(x,s,w,d):
	piece(x,1.8,s,w,3.6,d,WALL,"plaster")
	piece(x,.685,s,w+.018,1.37,d+.018,JADE,"plaster")
	piece(x,.105,s,w+.052,.21,d+.052,IRON,"concrete")
	piece(x,1.366,s,w+.034,.064,d+.034,TRIM)
	solid(x,1.8,s,w,3.6,d)

func frame():
	piece(18,-.016,159,14,.054,10,"948772","tile")
	piece(18,3.58,159,14.28,.16,10.24,WALL,"plaster")
	solid(18,3.58,159,14.28,.16,10.24)
	for side in [-1.,1.]:
		var s=159.+side*5.
		var gap=1.5 if side<0. else 2.4
		for mirror in [-1.,1.]:
			wall(18.+mirror*(3.5+gap*.25),s,7.-gap*.5,.22)
			piece(18.+mirror*(gap*.5+.08),1.25,s,.16,2.5,.32,TRIM)
			piece(18.+mirror*6.96,1.81,s,.34,3.62,.36,WALL,"concrete")
			for i in 2:
				var x=18.+mirror*(3.33+2.23*i)
				piece(x,1.96,s,1.69,2.18,.29,TRIM)
				piece(x,1.96,s,1.5,1.98,.3,"494b46")
				# Some panes are lit. Others were patched with old shutters.
				for k in [-1.,1.]:
					for j in 2:
						var lit=mirror*side>0 and (j==1 or i==1)
						piece(x+k*.364,1.64+j*.979,s,.658,1.214-.544*j,.314,PANE if lit else "867662","plaster" if lit else "steel")
				piece(x,.905,s,1.83,.1,.52,WALL,"concrete")
				piece(x,.986,s+side*.212,1.81,.064,.096,SNOW,"snow")
				if i==1 and mirror*side<0:
					piece(x,1.88,s+side*.19,1.84,.197,.047,WOOD,"wood",0,.27*mirror)
		piece(18,3.025,s,gap,1.15,.22,WALL,"plaster")
		solid(18,3.025,s,gap,1.15,.22)
		piece(18,2.53,s,gap+.46,.16,.33,TRIM)
		wall(18.+side*7.,159,.22,9.79)
		# Snow-capped roof and timber end gables.
		piece(18,3.61,s,14.68,.225,.64,TRIM)
		piece(18,4.41,159+side*2.747,15.25,.218,5.76,IRON,"steel",side*.289)
		piece(18,4.546,159+side*2.79,15.24,.117,5.72,SNOW,"snow",side*.289)
		for i in 12:piece(18+side*7.,3.732+i*.13,159,.21,.132,9.83-i*.82,JADE,"wood")
		piece(18+side*7.13,3.554,159,.2,.23,10.84,TRIM)
		piece(18+side*7.134,4.153,159,.114,.776,1.68,IRON)
		for j in 6:piece(18+side*7.199,3.866+j*.113,159,.086,.039,1.51,TRIM)
		piece(18+side*6.65,1.838,153.76,.117,3.676,.125,IRON)
	piece(18,5.41,159,15.3,.126,.34,SNOW,"snow")
	piece(12.43,5.63,159.73,.65,2.14,.55,"875543","brick")
	piece(12.43,6.68,159.73,.87,.17,.76,IRON)
	piece(12.43,6.793,159.73,.86,.08,.74,SNOW,"snow")

func porch():
	# Painted enamel station board and a clock above the original canopy.
	piece(18,4.405,154.46,3.22,2.79,2.13,JADE,"wood")
	piece(18,5.836,154.46,3.68,.16,2.56,TRIM)
	piece(18,5.977,154.46,3.72,.137,2.57,SNOW,"snow")
	piece(18,3.533,153.308,6.47,.971,.216,TRIM)
	piece(18,3.533,153.186,6.33,.814,.046,OXIDE)
	sign_text("С Е В Е Р Н Ы Й   Б Е Р Е Г",18,3.527,153.155,.424,PI)
	zone.put("wall_clock",18,153.336,1.316,4.192,PI)
	zone.put("wall_clock",18,154.212,.6,2.75)
	for side in [-1.,1.]:
		var x=18+side*1.927
		piece(x,1.4,151.94,.127,2.8,.127,TRIM)
		piece(x,.168,151.94,.315,.336,.3,IRON,"concrete")
		piece(x,2.414,152.423,.097,.096,1.19,TRIM,"steel",-.68)
		solid(x,1.39,151.94,.21,2.78,.21,"metal")
		piece(18.+side*1.46,4.86,153.37,.12,1.713,.165,TRIM)
		piece(18.+side*2.6,3.014,153.46,.072,.074,1.08,IRON)
	piece(18,2.803,152.944,4.36,.15,2.37,TRIM)
	piece(18,2.935,152.94,4.38,.116,2.38,SNOW,"snow")
	solid(18,2.803,152.944,4.36,.15,2.37,"metal")
	piece(18,2.677,153.206,1.024,.113,.266,LIGHT,"")
	zone.light(Vector3(18,2.469,153.068),1.43,4.8,"ffb566")
	piece(18,2.95,164.18,5.54,.672,.131,TRIM)
	sign_text("СЕВЕРНЫЙ БЕРЕГ",18,2.936,164.262,.342)
	piece(18,2.95,163.818,2.96,.425,.122,TRIM)
	sign_text("НА ПЛАТФОРМУ",18,2.944,163.745,.236,PI)

func tickets():
	wall(16.26,155.64,.16,3.082)
	piece(13.68,.465,157.2,5.19,.93,.21,JADE,"wood")
	piece(13.68,.92,157.296,5.19,.09,.68,WOOD,"wood")
	solid(13.68,.48,157.296,5.19,.96,.68,"wood")
	piece(13.68,2.823,157.2,5.19,1.38,.21,WALL,"plaster")
	solid(13.68,2.823,157.2,5.19,1.38,.21)
	for x in [11.28,13.52,15.527,16.13]:
		piece(x,1.56,157.2,.118,1.23,.126,TRIM)
		solid(x,1.56,157.2,.118,1.23,.126,"metal")
	for i in 24:
		var x=11.447+i*.194
		if x<14.06 or x>14.96:piece(x,1.56,157.2,.035,1.197,.04,IRON)
		else:piece(x,1.966,157.2,.035,.357,.04,IRON)
	piece(13.68,1.795,157.2,5.19,.056,.084,IRON)
	piece(14.45,2.52,157.35,2.12,.55,.119,OXIDE)
	sign_text("КАССА",14.45,2.518,157.425,.318)
	piece(14.45,2.153,157.437,.841,.051,.214,LIGHT,"")
	zone.put("desk_phone",15.69,157.383,.099,.968,-.22)
	zone.put("paper_stack",13.02,157.382,.025,.968,.16)
	zone.put("conference_chair",14.53,155.99,1.01,.012,-.32)
	zone.put("Metal_cabinet_1",11.635,155.24,1.81,.012,PI*.5)
	zone.light(Vector3(14.54,1.946,157.709),.88,3.64,"ffce85")
	# Handwritten timetable and a pasted-over cancellation notice.
	piece(12.309,1.596,157.366,1.815,1.191,.107,TRIM)
	sign_text("РАСПИСАНИЕ",12.317,2.028,157.434,.159)
	for i in 6:
		piece(12.307,1.903-i*.14,157.425,1.706,.011,.012,WALL,"")
		sign_text(["05   07.15","11   08.49","29   12.26","16   16.22","03   18.04","27   21.17"][i],11.917,1.843-i*.14,157.443,.107)
	piece(12.714,1.613,157.47,.825,.382,.016,WALL,"",0,-.109)
	sign_text("ОТМЕНА",12.706,1.606,157.487,.145,0.,OXIDE)

func luggage():
	for s in [157.48,158.999,160.52]:
		for x in [23.74,24.536]:
			piece(x,.96,s,.063,1.92,.059,TRIM)
	for y in [.125,.766,1.472,1.9]:
		piece(24.138,y,159.,.86,.088,3.095,WOOD,"wood")
		piece(23.698,y,159.,.043,.102,3.098,TRIM)
		# Keep the open front out of eye-to-item rays on the middle shelf.
		solid(24.138,y,159.,.86,.088,3.095,"wood")
	solid(24.544,1.,159.,.061,1.94,3.095,"metal")
	zone.put("Box_wood",24.102,159.999,.48,.17,.082)
	zone.put("Bags_1",24.194,157.947,.57,.813,PI*.5)
	zone.put("Bottles",24.195,158.352,.259,1.52)
	for p in [Vector3(24.037,.17,158.63),Vector3(24.013,1.52,160.06)]:
		piece(p.x,p.y+.181,p.z,.489,.362,.747,OXIDE,"cloth")
		for side in [-1.,1.]:piece(p.x,p.y+.181,p.z+.22*side,.51,.382,.068,TRIM)
		piece(p.x,p.y+.387,p.z,.078,.056,.212,IRON)
	piece(24.789,2.31,159,.126,.43,1.531,TRIM)
	sign_text("БАГАЖ",24.71,2.311,159,.247,-PI*.5)
	zone.light(Vector3(23.17,2.331,159.196),.99,3.38,"ffdcaa")

func waiting():
	for x in [13.328,21.67]:
		for s in [161.19,163.09]:
			for dx in [-1.41,0.,1.41]:
				piece(x+dx,.216,s,.074,.432,.5,IRON)
				piece(x+dx,.491,s+.242,.063,.982,.081,IRON)
			for j in 4:piece(x,.449,s-.229+j*.125,3.39,.065,.109,WOOD,"wood")
			for j in 3:piece(x,.633+j*.136,s+.184,3.39,.106,.076,WOOD,"wood")
			solid(x,.491,s,3.38,.98,.55,"wood")
		for s in [158.91,162.091]:
			piece(x,3.322,s,1.48,.235,.391,TRIM)
			piece(x,3.176,s,1.39,.072,.31,LIGHT,"")
			zone.light(Vector3(x,3.033,s),1.19,5.5,"ffdfab")
		for j in 14:piece(x+.105*j-.678,.5,163.733,.083,.693,.15,WALL)
	zone.light(Vector3(18,2.989,155.754),1.31,6.45,"c9d6d8")
	zone.light(Vector3(18,2.995,162.384),1.26,5.38,"c9d6d8")
	zone.put("mug",13.189,161.163,.108,.485,.31)
	zone.put("paper_stack",13.512,161.154,.015,.485,-.21)
	zone.put("Box_wood",23.887,155.462,.739,.011,.28,true)
	zone.put("GarbageBag",23.283,155.29,.598,.011,.68,true)
	piece(18,.023,155.356,2.085,.012,2.24,"433d35","cloth")
	piece(18,.023,163.097,2.36,.012,1.63,"433d35","cloth")
