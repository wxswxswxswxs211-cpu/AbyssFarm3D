extends "res://marsh_arm.gd"
# Keep the project's animated hierarchy and named joints. Design relief
# in a common rest space in mm, then return it to each original joint.
const IDS=["sling1","sling2","double12"]
const CAST=preload("res://case_horizon.gd")
var die=Transform3D.IDENTITY
var normal_die=Basis.IDENTITY
var rifle=false
var paired=false

# The same projecting frame covers both the grafts and the base geometry.
func corner(p,n,uv,ink,cell):
	var q=stamp*p
	var normal=stamp.basis*n
	var k=normal.abs().max_axis_index() if project<0 else project
	var tex=Vector2(q.y,q.z) if k==0 else Vector2(q.y,q.x) if k==2 else Vector2(q.x,q.z)
	if angle_grain and cell in [WEB,GRAIN,CARE]:tex=tex.rotated(.96)
	geo.set_color(ink)
	geo.set_uv(uv if cell in [16,17] else tex*.001)
	geo.set_uv2(Vector2(cell,edge_value))
	geo.set_normal((normal_die*normal).normalized())
	geo.add_vertex(die*(q*.001))

func read_form(m):
	var tr=m.transform
	var normal=tr.basis.inverse().transposed()
	var label=String(m.name)
	var finish=Color("383d40")
	var field=METAL
	match label:
		"Stock":
			finish=Color("80503b" if paired else "784536")
			field=GRAIN
			angle_grain=true
		"##sosgStock_1":
			finish=Color("7f4e37" if paired else "825340")
			field=GRAIN
		"##Shells_0","##Shells_1":finish=Color("83352c")
		"##sosgStock_0","##sosgStock_twin":finish=Color("313538")
		"##SSHammer_0","##Trigger_0","Lever":finish=Color("686865")
		"Receiver":finish=Color("565857" if paired else "454647")
		"Bolt","BoltCatch":finish=Color("6a7176")
		"Mag1":finish=Color("52575c")
		"Trigger":finish=Color("41444b")
		"Safety":finish=Color("484c4b")
		"sosgStock_Bead":finish=Color("d8ac68")
	var paint_heel=Color("353938")
	var paint_steel=Color("383d41")
	var paint_grip=Color("32342f")
	var paint_rail=Color("454749")
	var paint_jacket=Color("494b4d")
	var brass=Color("be9558")
	for l in m.mesh.get_surface_count():
		var a=m.mesh.surface_get_arrays(l)
		var idx=a[Mesh.ARRAY_INDEX]
		var pts=tr*a[Mesh.ARRAY_VERTEX]
		var normals=a[Mesh.ARRAY_NORMAL]
		var count=idx.size() if idx!=null else pts.size()
		for j in range(0,count,3):
			var i0=idx[j] if idx!=null else j
			var i1=idx[j+1] if idx!=null else j+1
			var i2=idx[j+2] if idx!=null else j+2
			var p=pts[i0]
			var q=pts[i1]
			var r=pts[i2]
			var face=(q-p).cross(r-p)
			if face.length_squared()<1.e-21:continue
			var pos=(p+q+r)*333.333333
			var cell=field
			var shade=finish
			project=face.abs().max_axis_index()
			if label=="Main":
				if pos.y<-255.:
					cell=HIDE
					shade=paint_heel
				elif pos.z>-3. and pos.y<-123.:
					cell=WEB
					shade=paint_grip
				elif pos.y>46. and pos.y<230.:
					shade=paint_rail
					if absf(pos.z+65.)<11. and absf(pos.x)<20.:shade=paint_steel
				elif pos.y>231.:
					shade=paint_jacket
				else:shade=paint_steel
			elif label.begins_with("##Shells_"):
				if pos.y<(-133. if paired else -49.):shade=brass
				else:cell=HIDE
			var a0=normal*normals[i0]
			var a1=normal*normals[i1]
			var a2=normal*normals[i2]
			# A few folded return facets have smoothed normals on the
			# opposite side of the fold. Harden only those creases.
			if face.dot(a0.normalized()+a1.normalized()+a2.normalized())>.12*face.length():
				a0=-face.normalized()
				a1=a0
				a2=a0
			corner(p*1000.,a0,O2,shade,cell)
			corner(q*1000.,a1,O2,shade,cell)
			corner(r*1000.,a2,O2,shade,cell)
	angle_grain=false
	project=-1

func forest_carbine():
	# The stocks have a rubber heel, a hollow tube and a raised cheek.
	# The camera line at the rear aperture stays clear of added metal.
	stamp.origin=Vector3(3.,0.,-64.7)
	cushion(-437.,-24.,79.,42.,10.)
	wrought([oval_row(-425.,38.,-22.,11.),oval_row(-413.,47.,-26.11,18.),
		oval_row(-316.,45.,-24.,16.31),oval_row(-285.,34.,-21.,10.41)],"4a4c44",HIDE,.73)
	for s in [-1.,1.]:
		rail(-407.,-327.,-4.,2.47,16.14,.94,"3b3e39",WEB,22.44*s)
		pin(Vector3(22.76*s,-318.,-5.),s,3.41,LIP,.41)
		coin(Vector3(20.71*s,-406.,18.),X*s,5.51,LIP,OX,.61)
		# Stamped fence around the magazine well and serial panel.
		cheek([[-57.,31.],[-51.,20.],[7.,19.],[11.,25.],[8.,64.],
			[-44.,67.],[-55.,52.]],3.41,"43474a",METAL,s*16.14,1.24)
		rail(-51.,7.,43.,2.42,22.84,1.11,"363b3f",METAL,17.67*s)
		type_line(key,Vector3(19.09*s,-21.,39.62),s,47.11,7.67,"a1a6a4")
		mark(Vector3(19.13*s,-21.,48.31),s,37.1,4.11,21,"8b918e")
		for y in [-148.,-82.,-67.,14.]:
			coin(Vector3(s*16.24,y,22.31),X*s,3.28,OX,DARK,.74+y*.014)
		rail(83.,187.,.0,4.74,19.21,1.83,"343831",HIDE,s*30.37)
		for j in 7:
			var y=87.+j*15.
			rail(y,y+10.,.0,4.61,19.34,1.76,"44463f",HIDE,s*32.21)
		for y in [62.,209.]:pin(Vector3(30.72*s,y,1.41),s,3.01,STEEL,.28)
		# Slim oval grip panels follow the rake of the existing hand.
		cheek([[-209.,143.],[-175.,88.],[-165.,76.],[-149.,83.],[-152.,102.],
			[-175.,145.],[-189.,155.],[-209.,152.]],3.61,"414239",WEB,s*12.61,1.07)
		pin(Vector3(14.*s,-183.,127.),s,3.17,OX,.76)
	turned(O,Y,[[-215.,17.],[-211.,19.6,SLATE],[-202.,19.6,BLUE],
		[-201.,18.12,OX],[-197.,19.38,LIP],[-193.,19.38,BLUE]],18)
	for j in 3:
		receiver_tube(29.+j*5.,32.+j*5.,.0,27.31,BLUE)
		receiver_tube(385.+j*4.,387.+j*4.,.0,12.32,LIP)
	for y in [282.,373.]:receiver_tube(y,y+4.31,.0,10.4,BLUE)
	crown(Vector3(0,433.,.0),11.27,3.84,OX,LIP,6.41)
	stamp=ID

func wells():
	# The sides and foot move with the animated magazine, including
	# the replacement object in the left hand.
	for s in [-1.,1.]:
		var x=3.+s*10.3
		for i in 3:
			var y=-42.+i*21.
			loop_bar([[y,6.],[y,48.],[y+3.8,75.],[y+10.,100.],[y+16.6,118.-.27*(y+12.)]],2.51,4.41,"414448",METAL,x)
		pin(Vector3(x,7.,64.),s,1.74,BLUE,.0,false)
	block(Vector3(3.,2.18,126.61),Vector3(24.12,68.,5.41),BLUE,METAL,Basis(X,-.292))

func weatherlock(label):
	var twin=paired
	var width=24.61 if twin else 18.54
	# Both fore-ends pivot around the old hinge. Their stocks remain still.
	stamp.origin=Vector3(0.,-83.58 if paired else .0,.0)
	if label=="Receiver":
		for side in [-1.,1.]:
			var x=side*(width-1.4)
			cheek([[-119.,-30.],[-101.,-46.],[-79.,-47.],[-55.,-54.],[-14.,-54.],
				[11.,-51.],[21.,-42.],[17.,-31.],[8.,-27.],[-23.,-26.],[-82.,-22.],
				[-107.,-21.]],3.51,"636566" if twin else "505252",METAL,x,1.36)
			loop_bar([[-106.,-31.],[-98.,-41.],[-81.,-44.],[-45.,-51.],[4.,-48.],
				[13.,-43.],[11.,-34.],[.0,-31.],[-21.,-29.],[-79.,-25.],[-103.,-26.]],
				1.27,1.14,"8f8d7e",METAL,x+side*1.43)
			coin(Vector3(x+1.58*side,9.,-40.11),X*side,6.47,BLUE,GREY,.48)
			pin(Vector3(x+1.61*side,-93.,-33.),side,3.56,BLUE,.42)
			type_line(key,Vector3(side*(width+.72),-44.,-39.87),side,60.,7.84,"b3aa96")
			mark(Vector3(side*(width+.72),-47.,-32.9),side,43.,4.72,21,"a9a798")
	elif label=="Stock":
		angle_grain=true
		for side in [-1.,1.]:
			cheek([[-249.,47.],[-219.,7.],[-186.,-12.],[-172.,-9.],[-177.,8.],
				[-204.,27.],[-221.,59.],[-239.,58.]],5.1,"503328",WEB,side*17.06,1.56)
			pin(Vector3(19.11*side,-223.,33.51),side,3.71,LIP,.87)
		angle_grain=false
		cheek([[-266.,65.],[-210.,77.],[-211.,85.],[-220.,88.],[-261.,78.],[-268.,73.]],
			31.8,"383333",HIDE,.0,2.45)
	elif label=="##sosgStock_1":
		for side in [-1.,1.]:
			var x=20.71 if paired else 16.13
			cheek([[56.,-41.],[63.,-51.],[167.,-54.],[202.,-51.],
				[166.,-42.],[94.,-33.],[67.,-34.]],3.31,"58382c",WEB,side*x,1.02)
		coin(Vector3(0.,93.,-25.),Z,5.61,SLATE,OX,.69)
	elif label in ["##sosgStock_0","##sosgStock_twin"]:
		var end=435.23 if paired else 268.08
		stamp.origin.x=13.8 if label=="##sosgStock_0" and paired else -13.8 if paired else .0
		var r=13.64 if paired else 15.61
		crown(Vector3(0,end+1.,-63.69),r,9.72,BLUE,LIP,7.11)
		turned(Vector3(0,end,-63.69),Y,[[-16.,r-.69],[-15.,r+.41,LIP],[-13.,r+.42,BLUE],[-11.,r-.66,OX]],21)
		if not paired:
			rail(-43.,237.,-80.,6.41,2.73,.74,BLUE)
			rail(233.,259.,-80.,4.3,2.3,.68,LIP)
			shaft(Vector3(0,255.,-82.),Vector3(0,259.,-82.),1.84,BRASS,METAL,9)
	elif label.begins_with("##Shells_"):
		stamp.origin.x=13.8 if label=="##Shells_0" and paired else -13.8 if paired else .0
		stamp.origin.z=-63.6
		var r=10.86 if paired else 12.17
		turned(O,Y,[[-58.,.0],[-58.,r+.6,BRASS],[-57.,r+.8,BRASS],[-56.,r+.77,"9e784c"],
			[-55.61,r+.21,BRASS],[-48.21,r+.21,BRASS],[-47.72,r-.51,LIP]],17)
		coin(Vector3(0,-58.,0),-Y,3.67,STEEL,"a4885c")
	stamp=ID

func restore_source(z,id,ob,shaded=true):
	treat(z)
	key=id
	rifle=id=="sling1"
	paired=id=="double12"
	polish_now=false
	node=Node3D.new()
	var sources={}
	var rot=Basis(Vector3.RIGHT,-PI*.5) if rifle else Basis(Vector3.UP,PI)*Basis(Vector3.RIGHT,PI*.5)
	for item in ob.find_children("*","MeshInstance3D",true,false):
		if item.skin or item.name.begins_with("Bullet"):continue
		sources[item.name]=item
		if item.name=="Mag2":continue
		var part=MeshInstance3D.new()
		part.name=item.name
		part.mesh=item.mesh
		node.add_child(part)
		part.owner=node
		# Walk up in local space. Attaching this gun while a camera is
		# far from the world origin should not affect the bake key.
		var rel=item.transform
		var next=item.get_parent_node_3d()
		while next and next!=ob:
			rel=next.transform*rel
			next=next.get_parent_node_3d()
		part.transform=Transform3D(rot,O)*rel
	var center=z.bounds(node).get_center()
	for part in node.get_children():
		part.position-=center
		die=part.transform.affine_inverse()
		normal_die=part.transform.basis.transposed()
		begin()
		read_form(part)
		if rifle:
			if part.name=="Main":forest_carbine()
			elif part.name=="Mag1":wells()
		else:weatherlock(String(part.name))
		geo.index()
		geo.generate_tangents()
		part.mesh=geo.commit()
		part.mesh.resource_name=String(part.name)
		part.material_override=blueing
		geo=null
	if shaded:CAST.apply(id,node)
	if rifle:
		for part in node.get_children():
			var m=sources[part.name]
			m.mesh=part.mesh
			m.material_override=part.material_override
		if &"Mag2" in sources:
			sources.Mag2.mesh=sources.Mag1.mesh
			sources.Mag2.material_override=sources.Mag1.material_override
	save(z,id)

# Card renderer and authoring use the exact same rest frame as setup.
func from_rest(z,id,shaded=true):
	var m4=id=="sling1"
	var ob=z.make_asset("ref_m4" if m4 else "ref_romero")
	z.add_child(ob)
	var ap=ob.find_children("*","AnimationPlayer",true,false)[0]
	ap.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for clip in ap.get_animation_list():
		if (m4 and clip.begins_with("Armature") and "|Idle|" in clip) or (not m4 and clip.ends_with("2hrAim")):
			ap.play(clip)
			ap.advance(.006)
			break
	if id=="double12":preload("res://range_forms.gd").new().twin_barrels(ob)
	restore_source(z,id,ob,shaded)
	ob.free()
