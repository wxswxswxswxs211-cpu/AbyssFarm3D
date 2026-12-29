extends "res://wild_surface.gd"
const RUSSET="9e5029"
const BISQUE="d5a273"
const CHIN="f1dfbd"
const BROWN="593326"
const FUR="ae5933"
const ROOT=Vector3(.0,.103,.077)
var part:MeshInstance3D

func joint(id:String,base:Vector3,parent:Node3D):
	if part:part.mesh=commit()
	pivot=base
	part=MeshInstance3D.new()
	part.name=id
	parent.add_child(part)
	part.position=base-parent.get_meta("anchor",O)
	part.set_meta("anchor",base)
	part.owner=parent.owner if parent.owner else parent
	begin(pigment)
	return part

func build(root):
	pigment=finish_map()
	var torso=joint("Body",Y*.089,root)
	var pelt=["783e23",FUR,CHIN]
	sections([
		[Vector3(.0,.119,-.108),.0,.0,BISQUE],
		[Vector3(.0,.114,-.086),.036,.052,pelt],
		[Vector3(.0,.108,-.052),.044,.059,pelt],
		[Vector3(.0,.093,-.006),.048,.056,pelt],
		[Vector3(.0,.088,.043),.056,.059,["7e3d22","b85d30",CHIN]],
		[Vector3(.0,.086,.073),.046,.055,["874728",RUSSET,BISQUE]],
		[Vector3(.0,.098,.101),.0,.0,RUSSET]],10,Z,359.)
	head(torso)
	for s in [-1.,1.]:
		leg(torso,s,true)
		leg(torso,s,false)
	tail(torso)
	var seed=Vector3(.0,.087,-.167)
	var nut=joint("Hazel",seed,torso)
	sections([[seed-Y*.017,.0,.0,"94512e"],[seed-Y*.002,.012,.012,"bf7b40"],
		[seed+Y*.006,.012,.012,"ac6735"],[seed+Y*.008,.013,.013,"62472e"],
		[seed+Y*.014,.007,.007,"654a36"],[seed+Y*.016,.0,.0,"6e4d30"]],6,Y,380.)
	nut.hide()
	part.mesh=commit()
	outline(root)

func head(torso):
	joint("Head",Vector3(.0,.127,-.072),torso)
	var fur=["9a4d29","c06d3c",CHIN]
	sections([
		[Vector3(.0,.135,-.193),.0,.0,BROWN],
		[Vector3(.0,.133,-.181),.021,.014,["985834",BISQUE,CHIN]],
		[Vector3(.0,.137,-.165),.029,.021,fur],
		[Vector3(.0,.148,-.142),.039,.037,fur],
		[Vector3(.0,.153,-.116),.048,.041,fur],
		[Vector3(.0,.152,-.089),.041,.04,["884123",RUSSET,CHIN]],
		[Vector3(.0,.141,-.064),.0,.0,FUR]],10,Z,485.)
	var nose=Vector3(.0,.138,-.191)
	disc(nose,Y*.39-Z,X,.0075,.0048,"513229",0,6)
	for s in [-1.,1.]:
		var n=Vector3(.849*s,.143,-.583).normalized()
		var q=Vector3(.0366*s,.154,-.148)
		var side=Vector3(s*.565,.067,.82)
		disc(q,n,side,.0138,.0118,"c89968",0,9)
		disc(q+n*.0007,n,side,.0124,.0107,"754931",0,9)
		disc(q+n*.0014,n,side,.0105,.0096,"241b17",0,10)
		disc(q+n*.0021+Y*.00076,n,side,.0082,.0081,"141417",0,8)
		disc(q+n*.0027+Y*.0048-side*.0028,n,side,.0027,.0023,"f9ead6",0,6)
		disc(q+n*.00265-Y*.0048+side*.0049,n,side,.0015,.001,"a9967b",0,5)
		patch([nose+X*.006*s,nose+X*.009*s+Z*.002,nose+X*.005*s-Y*.004],-Z,BROWN)
		patch([Vector3(.009*s,.126,-.188),Vector3(.026*s,.126,-.171),Vector3(.012*s,.124,-.183)],n,BROWN)
		# Ruff just below the ear. The light edge is part of the winter coat.
		for i in 3:
			var a=Vector3(s*.041,.153-.006*i,-.134+.004*i)
			var b=a+Vector3(s*(.009-.003*i),-.014-.003*i,.042-.004*i)
			leaf(a,b,Y*.005,X*s*.003,["b86134","c78b57","ddaf7b"][i],["a75930","b66837","d59e67"][i])
		for i in 3:
			var a=Vector3(s*.02,.132+.003*i,-.179+.004*i)
			var b=a+Vector3(s*(.037+i*.006),.018-.015*i,-.026+.005*i)
			patch([a,a+Y*.0006,b],-Z,"b6936e")
		var base=Vector3(s*.031,.178,-.093)
		var tip=base+Vector3(s*.008,.052,.015)
		var n2=Vector3(s*.43,.0,-.9).normalized()
		var tangent=Vector3(s*.9,.0,.43)
		var center=base.lerp(tip,.44)+n2*.005
		sections([[base-Y*.006,.008,.008,RUSSET],[base+Y*.015,.014,.009,"7f4126"],
			[tip-Y*.017,.011,.006,"643c2b"],[tip,.0,.0,"522d1c"]],7,O,466.)
		disc(center+n2*.0045,n2,tangent,.008,.02,"be7651")
		disc(center+n2*.005-Y*.004,n2,tangent,.005,.0115,"6c3924")
		for i in 4:
			var a=center+Y*.006+tangent*(i-1.5)*.0049
			patch([a-tangent*.0035,a+tangent*.004,tip+tangent*(i-1.45)*.005+Y*(.02-.004*i)+Z*.016],
				n2,["542e20","42271c","673720","854129"][i])

func leg(torso,s,front):
	var splay=X*s
	var h=Vector3(.036*s,.108,-.056) if front else Vector3(.042*s,.091,.043)
	var foot=Vector3(.035*s,.009,-.075) if front else Vector3(.051*s,.011,.033)
	var elbow=Vector3(.042*s,.064,-.038) if front else Vector3(.051*s,.047,.078)
	joint(("Paw" if front else "Foot")+("L" if s<0 else "R"),h,torso)
	if front:
		sections([[h+Y*.025,.0,.0,RUSSET],[h,.013,.019,FUR],
			[elbow,.012,.014,"c4723e"],[foot+Y*.012,.007,.009,RUSSET],[foot,.006,.007,BROWN]],6,-Y,411.)
	else:
		sections([[h+Y*.039,.0,.0,"874425"],[h+Y*.018,.019,.037,RUSSET],
			[h-Y*.012,.024,.046,FUR],[h-Y*.033+Z*.006,.023,.042,FUR],[elbow,.013,.021,"ae6335"],
			[foot+Z*.021,.011,.019,FUR],[foot,.0,.0,BROWN]],8,-Y,361.)
	var toes=foot-Z*(.027 if front else .036)
	sections([[toes,.0,.0,BROWN],[toes+Z*.009,.011,.005,BROWN],
		[foot,.009,.008,RUSSET],[foot+Z*(.013 if front else .034),.0,.0,RUSSET]],6,Z,456.)
	for j in range(-1,2):
		var v=toes+splay*(.006*j)+Z*.006
		patch([v+X*.003,v-X*.003,v-Z*.015+splay*.004*j-Y*.006],Y,"4f3727")

func tail(torso):
	joint("Brush",ROOT,torso)
	var sections_=[
		[ROOT-Z*.029,.0,.0,"783927"],
		[ROOT,.016,.018,"753722"],
		[Vector3(.0,.092,.15),.025,.029,["783520","a95531","db9863"]],
		[Vector3(.0,.124,.203),.035,.048,["8a4120","b96635","d59b60"]],
		[Vector3(.0,.174,.223),.038,.057,["804124","a34b23","e1aa72"]],
		[Vector3(.0,.216,.218),.041,.054,["78341a","ae5728","db9953"]],
		[Vector3(.0,.26,.19),.035,.049,["813918","ba682d","eeb880"]],
		[Vector3(.0,.276,.133),.028,.034,["8e492a","ca793e","efd1a1"]],
		[Vector3(.0,.264,.083),.008,.012,"dea16d"],
		[Vector3(.0,.25,.064),.0,.0,"d79155"]]
	sections(sections_,10,O,379.)
	# Guard hairs fan out along the changing tangent. Fine variation comes
	# from the mipmapped strand map, not hundreds of overlapping spikes.
	for j in range(2,8):
		var r=sections_[j]
		var dir=sections_[j-1][0].direction_to(sections_[j+1][0])
		var normal=dir.cross(X)
		for i in 14:
			var a=(i+.31*j)*TAU/14.
			var side=X*sin(a)+normal*cos(a)
			var q=X*sin(a)*r[1]+normal*cos(a)*r[2]
			var start=r[0]+q*.752-dir*.014
			var end=r[0]+q*(.964+.058*sin(5.7*a))+dir*(.024+.006*sin(a*9.))
			var c=["a9542c","b46834","934824","974421","c68145"][posmod(i+2*j,5)]
			if cos(a)<-.57:c="d79a5e" if j<6 else "dfb17b"
			patch([start-side.cross(dir)*.012,start+side.cross(dir)*.012,end],side,c)

# A single far silhouette; the tiny animal remains a solid shape when the
# viewing angle changes, even while running up or down the trunk.
func outline(root):
	begin(pigment);pivot=O
	var far=MeshInstance3D.new()
	far.name="Distant"
	root.add_child(far)
	far.owner=root
	far.hide()
	sections([[Vector3(.0,.134,-.192),.0,.0,BROWN],[Vector3(.0,.15,-.122),.044,.046,FUR],
		[Vector3(.0,.115,-.073),.038,.046,[RUSSET,FUR,CHIN]],[Vector3(.0,.081,.039),.064,.074,[RUSSET,RUSSET,BISQUE]],
		[Vector3(.0,.09,.101),.0,.0,RUSSET]],6)
	for s in [-1.,1.]:
		patch([Vector3(.045*s,.18,-.106),Vector3(.024*s,.236,-.083),Vector3(.008*s,.17,-.081)],-Z,BROWN)
		for z in [-.057,.043]:
			var mid=Vector3(s*.033,.075,z)
			patch([mid+Z*.024,mid-Z*.016,mid-Z*.03-Y*.071,mid+Z*.01-Y*.073],X*s,RUSSET)
	sections([[ROOT,.012,.014,RUSSET],[Vector3(.0,.114,.189),.03,.043,FUR],[Vector3(.0,.182,.221),.044,.058,RUSSET],
		[Vector3(.0,.261,.181),.038,.051,FUR],[Vector3(.0,.259,.074),.0,.0,BISQUE]],6,O)
	far.mesh=commit()

static func move(g,s,t,distance,dt):
	var n:Node3D=s.n
	var prev=s.height
	s.alert=5. if distance<3.2 else maxf(.0,s.alert-dt)
	# Turn around the contact normal with all four feet towards the bark.
	# Only start descending when the head is pointing down the trunk.
	var down=s.alert<=0. and prev>.0
	s.flip=move_toward(s.flip,1. if down else .0,dt*3.16)
	if (down and s.flip>=.999) or (not down and s.flip<=.001):
		s.height=move_toward(prev,1. if s.alert>0. else .0,dt*(.88 if s.alert>0. else .513))
	var climb=smoothstep(.001,.184,s.height)
	var rise=s.height*2.02
	if climb>.999 and down:s.time=.285
	if s.height<=0.:s.time+=dt
	var phase=s.time*1.826
	var bound=sin(phase)
	var travel=.64-.287*cos(phase)
	var v=s.tree+s.axis*travel
	v.y=g.region.ground_at(v.x,v.z)+.003
	var shape=s.bark.rings if s.bark is Dictionary else s.bark
	var size=.0 if shape is Array else absf(shape.x)
	var lean=.0
	var center=s.tree
	var radius=.107
	if shape is Array:
		for j in range(1,shape.size()):
			var a=shape[j-1]
			var b=shape[j]
			if b.y<rise and j<shape.size()-1:continue
			var ring=a.lerp(b,clampf((rise-a.y)/(b.y-a.y),.0,1.))
			center+=Vector3(ring.x,.0,ring.z)
			radius=ring.w
			var delta=b-a
			var slope=(s.axis.x*delta.x+s.axis.z*delta.z+delta.w)/delta.y
			lean=clampf(slope,-.097,.097)*smoothstep(.0,.085,minf(rise-a.y,b.y-rise))
			break
	elif size>1.:
		var u=(rise-shape.z)/size
		if shape.x>0.:
			var a=Vector3(.003,0.,-.002);var b=Vector3(.012,0.,-.009);var c=Vector3(-.023,0.,.008)
			var local=a*minf(u/.083,1.) if u<.083 else a.lerp(b,(u-.083)/.213) if u<.296 else b.lerp(c,(u-.296)/.288)
			center+=local.rotated(Y,shape.y)*size
			var lower=lerpf(.041,.026,clampf(u/.047144,.0,1.))
			var upper=lerpf(.026,.019,clampf((u-.047144)/.035856,.0,1.))
			radius=size*(lower if u<.047144 else upper if u<.083 else maxf(.011,.019-.014*(u-.083)))
		else:
			var lower=lerpf(.035,.019,clampf(u/.049,.0,1.))
			var upper=lerpf(.019,.014,clampf((u-.049)/.033,.0,1.))
			radius=size*(lower if u<.049 else upper if u<.082 else maxf(.008,.014-.0094*(u-.082)))
	var trunk=center+s.axis*(radius*.947+.001)
	var on_ground=1.-climb
	var moving=absf(bound)*on_ground
	var leap=maxf(.0,sin(t*14.8))*moving
	n.position=v.lerp(trunk,climb)+Y*(rise+.027*leap)
	var turn=lerpf(smoothstep(-.464,.464,bound),s.flip,smoothstep(.0,.159,s.height))
	n.basis=Basis(Y,atan2(s.axis.x,s.axis.z))*Basis(X,(PI*.5+lean)*climb)*Basis(Y,PI*turn)
	var body=n.get_node("Body")
	var far=n.get_node("Distant")
	if distance>21. or distance<17.:
		far.visible=distance>21.
		body.visible=not far.visible
	if far.visible:return
	var scurry=sin(t*17.)*climb if not is_equal_approx(prev,s.height) else .0
	var hop=sin(t*14.8)*moving
	var rise_up=(1.-smoothstep(.01,.52,absf(bound)))*on_ground
	var nibble=(.072*sin(t*25.)-.18)*rise_up
	# Rear up around the back paws, not the centre of the torso. Keep
	# the tail in balance and tuck both forearms while holding food.
	var joint=Vector3(.0,.01,.033)
	var hip=body.get_meta("anchor")
	body.rotation.x=.814*rise_up
	body.position=joint+body.basis*(hip-joint)
	body.get_node("Brush").rotation=Vector3(.139*sin(t*2.1)+.238*hop-.576*climb-.96*rise_up,.197*sin(t*3.),.0)
	body.get_node("Head").rotation=Vector3(nibble-.235*rise_up+.041*cos(9.*t),.316*sin(t*3.4)*(1.-rise_up),.063*sin(t*2.6))
	var seed=body.get_node("Hazel")
	seed.visible=rise_up>.669
	if seed.visible:seed.scale=Vector3.ONE*maxf(.001,smoothstep(.669,.968,rise_up))
	for k in ["L","R"]:
		var gait=scurry*(1. if k=="L" else -1.)
		var foot=body.get_node("Foot"+k)
		var hinge=foot.get_meta("anchor")
		foot.rotation.x=hop*.592+gait*.312-.62*rise_up
		foot.position=hinge-hip+(Basis(X,-.62*rise_up)*(hinge-joint)-(hinge-joint))
		var paw=body.get_node("Paw"+k)
		paw.rotation=Vector3(-hop*.56-gait*.352+rise_up*1.178+nibble,.225*rise_up*(-1. if k=="L" else 1.),.0)
