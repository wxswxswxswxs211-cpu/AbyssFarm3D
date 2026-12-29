extends "res://wild_surface.gd"
# A compact shepherd cross and a darker dog on the trail. Both bind directly
# to the supplied skeleton. Keep the clips, paw pivots and actual ground plane.
const LOCKS=["root","hips","spine","chest","neck","head","thighFL","shinFL","footFL","thighFR","shinFR","footFR","tail1","tail2","thighBL","shinBL","footBL","thighBR","shinBR","footBR"]
const MUZZLE="322f2c"
const BLACK="1d1c1b"
const CREAM="e6d2ab"
var dog_mesh={}
var atlas
var guard
var saddle
var sides
var sand
var neck
var dusk

# Shorten only the muzzle in front of the stop, preserving the jaw seam
# and the original eye, skull, ear and collar pivots.
func vertex(p:Vector3,n:Vector3,c:Color,uv:Vector2,bone):
	if is_same(bone,5) and p.z<-.38:
		p.z=-.38+(p.z+.38)*.79
		p.y+=(-.38-p.z)*.044
	super.vertex(p,n,c,uv,bone)

func dress(root,field:bool):
	var surface=root.find_child("Animal_Dog",true,false)
	if not surface is MeshInstance3D or not surface.skin:return false
	if not dog_mesh.has(field):
		var rig=surface.get_node(surface.skeleton)
		if surface.skin.get_bind_count()!=LOCKS.size():return false
		for i in LOCKS.size():
			var bind=surface.skin.get_bind_bone(i)
			if bind<0 or rig.get_bone_name(bind)!=LOCKS[i]:return false
		if not atlas:atlas=finish_map()
		dusk=field
		guard="383530" if field else "46352b"
		saddle="242322" if field else "312b26"
		sides="594e43" if field else "9a653c"
		sand="be935d" if field else "d99b57"
		neck="ceb798" if field else "e6c490"
		begin(atlas,true)
		trunk()
		face()
		for s in [-1.,1.]:
			ear(s)
			leg(s,true,6 if s>0. else 9)
			leg(s,false,14 if s>0. else 17)
		dog_mesh[field]=commit()
	surface.mesh=dog_mesh[field]
	return true

func trunk():
	var belt=[saddle,guard,sand]
	var pelt=[guard,sides,neck]
	sections([
		[Vector3(.0,.36,-.273),.0,.0,neck,[3,4,.27]],
		[Vector3(.0,.374,-.209),.079,.117,pelt,[3,4,.19]],
		[Vector3(.0,.373,-.148),.098,.134,belt,3],
		[Vector3(.0,.365,-.056),.104,.122,belt,[3,2,.338]],
		[Vector3(.0,.372,.026),.092,.103,belt,2],
		[Vector3(.0,.39,.081),.079,.086,pelt,[2,1,.642]],
		[Vector3(.0,.388,.162),.098,.099,pelt,1],
		[Vector3(.0,.399,.22),.081,.078,[guard,sides,sand],1],
		[Vector3(.0,.387,.262),.0,.0,sides,1]],12)
	# Ruff grows out of the brisket. A pale bib and two ridges at the cheeks.
	sections([
		[Vector3(.0,.26,-.164),.0,.0,neck,3],
		[Vector3(.0,.364,-.18),.091,.115,[neck,sides,sides],[3,4,.28]],
		[Vector3(.0,.449,-.19),.099,.112,[neck,sides,saddle],[3,4,.68]],
		[Vector3(.0,.51,-.239),.083,.091,[neck,sides,guard],4],
		[Vector3(.0,.54,-.29),.078,.076,[neck,sides,guard],[4,5,.52]],
		[Vector3(.0,.566,-.336),.0,.0,sides,5]],10,O,145.)
	# A tired red woven collar, only on the town dog.
	if not dusk:
		var a=Vector3(.0,.438,-.192)
		var q=Vector3(.0,.828,-.56).normalized()
		sections([[a+q*.019,.101,.116,"59352d",4],[a+q*.023,.102,.117,"93523b",4],
			[a+q*.043,.1,.114,"763529",4],[a+q*.047,.099,.113,"43271f",4]],10,q,149.)
		disc(Vector3(.0,.38,-.308),-Z,X,.016,.019,"b19457",4,8)
		disc(Vector3(.0,.382,-.309),-Z,X,.008,.009,"816444",4,6)
	sections([
		[Vector3(.0,.424,.179),.038,.042,guard,1],
		[Vector3(.0,.422,.244),.042,.046,[guard,sides,sand],12],
		[Vector3(.0,.41,.316),.043,.048,[saddle,sides,neck],[12,13,.38]],
		[Vector3(.0,.361,.4),.033,.039,[saddle,sides,sand],13],
		[Vector3(.0,.332,.466),.021,.024,guard,13],
		[Vector3(.0,.326,.496),.0,.0,saddle,13]],8,O,135.)

func face():
	# Ears, nose, jaw and markings share the skull bone. The break between
	# the forehead and long muzzle leaves the eyes readable in profile.
	sections([
		[Vector3(.0,.495,-.478),.0,.0,BLACK,5],
		[Vector3(.0,.494,-.462),.029,.021,["393331","423d36","716458"],5],
		[Vector3(.0,.502,-.413),.038,.025,[guard,MUZZLE,"8e7c65"],5],
		[Vector3(.0,.515,-.379),.051,.036,[guard,MUZZLE,neck],5],
		[Vector3(.0,.531,-.359),.062,.055,[sides,guard,neck],5],
		[Vector3(.0,.54,-.326),.083,.07,[guard,sides,sand],5],
		[Vector3(.0,.543,-.293),.085,.071,[guard,sides,neck],5],
		[Vector3(.0,.539,-.247),.049,.051,sides,5],
		[Vector3(.0,.533,-.229),.0,.0,guard,5]],12,Z,203.)
	sections([
		[Vector3(.0,.474,-.46),.0,.0,BLACK,5],
		[Vector3(.0,.472,-.442),.024,.011,[BLACK,"453d34","b3a18c"],5],
		[Vector3(.0,.474,-.394),.032,.016,[BLACK,"655347",neck],5],
		[Vector3(.0,.481,-.344),.046,.02,[MUZZLE,sand,CREAM],5],
		[Vector3(.0,.509,-.304),.0,.0,sides,5]],8,Z,163.)
	sections([[Vector3(.0,.501,-.491),.0,.0,"232222",5],
		[Vector3(.0,.502,-.486),.022,.013,["413d3d",BLACK,BLACK],5],
		[Vector3(.0,.505,-.47),.026,.016,["4c4843",BLACK,BLACK],5],
		[Vector3(.0,.502,-.457),.0,.0,MUZZLE,5]],8,Z,.0)
	for s in [-1.,1.]:
		var n=Vector3(s*.799,.141,-.588).normalized()
		var u=Vector3(s*.588,.087,.797)
		var c=Vector3(s*.0533,.5472,-.366)
		disc(c-n*.002,n,u,.0235,.017,"44352a",5)
		disc(c+n*.0002,n,u,.015,.0105,BLACK,5,8)
		disc(c+n*.0011,n,u,.0082,.0074,"72482b",5,8)
		disc(c+n*.0016+Y*.001,n,u,.0065,.006,"1c1816",5)
		disc(c+n*.002-u*.003+Y*.0041,n,u,.0018,.0019,"f4e9d2",5,5)
		var brow=c+Y*.0131+n*.0004
		disc(brow,n,u,.012,.004,"bf8a56" if not dusk else "a07752",5)
		disc(Vector3(s*.011,.501,-.489),Vector3(.41*s,.12,-.91),X,.005,.0036,"0e0f11",5)
		patch([Vector3(s*.029,.479,-.463),Vector3(s*.038,.482,-.414),Vector3(s*.048,.493,-.379),
			Vector3(s*.039,.477,-.412),Vector3(s*.022,.474,-.457)],X*s,"251e1d",5)
		# At the cheek the ruff blends into the skull instead of loose cards.
		var cheek=Vector3(s*.071,.52,-.327)
		disc(cheek,n*.39+X*s*.61,u,.018,.0095,sides,5)

func ear(s):
	var bent=s<0. and not dusk
	var tip=Vector3(s*.094,.632,-.253) if bent else Vector3(s*.081,.683,-.259)
	var inner=Vector3(s*.055,.617,-.289)
	var high=Vector3(s*.068,.64,-.248)
	var base=Vector3(s*.052,.579,-.276)
	var edge=[Vector3(s*.019,.584,-.306),Vector3(s*.037,.635,-.284),tip,
		Vector3(.092*s,.616,-.257),Vector3(.087*s,.572,-.274)]
	if bent:
		edge[1]=Vector3(s*.047,.622,-.285)
		edge[3]=Vector3(.097*s,.608,-.253)
		high=Vector3(s*.069,.614,-.25)
		inner=Vector3(s*.059,.605,-.296)
	for i in edge.size():
		var a=edge[i];var b=edge[(i+1)%edge.size()]
		var l=a.lerp(inner,.29)-Z*.009
		var r=b.lerp(inner,.29)-Z*.009
		patch([a,b,r,l],-Z+X*s*.27,saddle if i in [1,2] else guard,5)
		patch([l,r,inner],-Z-X*s*.21,["694636","986451","80513f","513629","664330"][i],5)
		patch([a,b,high],Z+X*s*.21,guard if i in [1,2] else sides,5)
	patch([edge.back(),edge[0],base+Z*.027],Y,sides,5)
	if bent:
		var fold=Vector3(s*.102,.594,-.312)
		patch([tip,edge[1],fold],Y-Z,guard,5)
		patch([tip,edge[3],fold],X*s,saddle,5)
		patch([edge[1],edge[3],fold],-Z,saddle,5)

func leg(s,front,k):
	var x=s*.0714
	var z=-.143 if front else .167
	var a=-.126 if front else .138
	var b=.137 if front else .169
	var bone=[k,k+1,.56]
	var sock=sand if s<0. and not front else neck
	var h=.075 if front else .095
	var ankle=[k+1,k+2,.45]
	var p=x*X
	# Front knees break backward. The lower hind limb returns through a hock.
	sections([
		[p+Vector3(.0,.448,z),.0,.0,guard,[k,3 if front else 1,.716]],
		[p+Vector3(.0,.382,z),.046 if front else .052,.059 if front else .081,sides,[k,3 if front else 1,.377]],
		[p+Vector3(.0,.304,a),.045,.055 if front else .071,sand if front else sides,k],
		[p+Vector3(.0,.235,a),.03,.033 if front else .046,sand,bone],
		[p+Vector3(.0,b,z+.007 if front else z+.044),.021,.021 if front else .026,sand,k+1],
		[p+Vector3(.0,h+.021,z+.007 if front else z+.019),.016,.019,sock,k+1],
		[p+Vector3(.0,h,z),.019,.022,sock,ankle],
		[p+Vector3(.0,.034,z-.006),.017,.019,sock,k+2],
		[p+Vector3(.0,.014,z-.015),.0,.0,sock,k+2]],7,-Y,147.)
	var toe=Vector3(x,.016,z-.024)
	sections([[toe-Z*.048,.0,.0,"534033",k+2],[toe-Z*.034,.024,.016,[sock,"b49b77","604733"],k+2],
		[toe+Y*.002,.029,.022,[sock,sock,"65523b"],k+2],[toe+Z*.025,.022,.019,[sock,sand,"735138"],k+2],
		[toe+Z*.041,.0,.0,"71634d",k+2]],8,Z,160.)
	for j in [-1.,1.]:
		patch([toe+Vector3(j*.012,-.004,-.046),toe+Vector3(j*.006,.007,-.044),toe+Vector3(j*.009,.017,-.026)],Y-Z,"5c493d",k+2)
