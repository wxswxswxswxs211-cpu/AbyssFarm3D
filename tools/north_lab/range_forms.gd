extends RefCounted

# Build the small props once and share the packed meshes across loose loot,
# inventory previews and both hands. Local +Y is the shooting direction.
var material=StandardMaterial3D.new()
var surface:SurfaceTool
var root:Node3D

func build(zone):
	material.vertex_color_use_as_albedo=true
	material.vertex_color_is_srgb=true
	material.roughness=.67
	for id in ["pistol","mag9","ammo9","buck12","slug12","bird12"]:
		root=Node3D.new()
		begin()
		match id:
			"pistol":handgun()
			"mag9":magazine(false)
			_:carton(id)
		var scene=PackedScene.new()
		scene.pack(root);root.free()
		zone.cache[id]=scene

func begin():
	surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material)

func finish(label):
	surface.index()
	var item=MeshInstance3D.new()
	item.mesh=surface.commit();item.name=label
	root.add_child(item);item.owner=root

func piece(mesh,at,color,angle=0.):
	var a=mesh.get_mesh_arrays()
	var rot=Basis(Vector3.RIGHT,angle)
	surface.set_color(Color(color))
	for i in a[Mesh.ARRAY_INDEX]:
		surface.set_normal(rot*a[Mesh.ARRAY_NORMAL][i])
		surface.add_vertex(at+rot*a[Mesh.ARRAY_VERTEX][i])

func block(p,size,color,angle=0.):
	var box=BoxMesh.new()
	box.size=size
	piece(box,p,color,angle)

func rod(p,r,h,color,angle=0.):
	var tube=CylinderMesh.new()
	tube.radial_segments=12;tube.rings=0
	tube.top_radius=r;tube.bottom_radius=r;tube.height=h
	piece(tube,p,color,angle)

func handgun():
	# Faded oxblood grip panels, raised checkering and steel frame.
	block(Vector3(0,.044,.009),Vector3(.03,.047,.111),"303335",.205)
	block(Vector3(0,.098,-.032),Vector3(.031,.174,.019),"4c5151")
	block(Vector3(0,.11,-.01),Vector3(.011,.007,.033),"343b3b",.1)
	block(Vector3(0,.083,.005),Vector3(.011,.054,.006),"343b3b")
	block(Vector3(0,.085,-.015),Vector3(.007,.006,.024),"1b2023",.33)
	for sign_ in [-1.,1.]:
		block(Vector3(.016*sign_,.041,.016),Vector3(.006,.04,.088),"694439",.205)
		for i in 8:
			block(Vector3(.019*sign_,.047-.002*i,-.017+i*.009),Vector3(.0018,.031,.0024),"916349",.205)
		block(Vector3(.017*sign_,.066,-.031),Vector3(.004,.031,.006),"181f22")
	finish("Frame")
	begin()
	block(Vector3(0,.106,-.05),Vector3(.034,.201,.024),"434949")
	block(Vector3(0,.107,-.062),Vector3(.027,.197,.005),"666c69")
	block(Vector3(0,.0028,-.049),Vector3(.021,.0056,.015),"232827")
	block(Vector3(0,.102,-.064),Vector3(.025,.043,.004),"242729")
	block(Vector3(0,.106,-.065),Vector3(.023,.031,.003),"8c8e84")
	rod(Vector3(0,.209,-.055),.0078,.009,"858885")
	rod(Vector3(0,.213,-.055),.0053,.002,"0d0f10")
	rod(Vector3(0,.207,-.041),.004,.004,"272729")
	block(Vector3(0,.195,-.068),Vector3(.004,.01,.008),"1d2326")
	block(Vector3(0,.189,-.069),Vector3(.002,.002,.003),"f2c877")
	for sign_ in [-1.,1.]:
		block(Vector3(.008*sign_,.032,-.068),Vector3(.009,.01,.008),"1a2022")
		block(Vector3(.007*sign_,.026,-.069),Vector3(.003,.002,.003),"dbc8a5")
		for i in 8:
			block(Vector3(.017*sign_,.018+i*.0048,-.051),Vector3(.0014,.002,.018),"242728",-.23)
	finish("Slide")
	begin();magazine(true)

func magazine(seated):
	if seated:
		block(Vector3(0,.032,.064),Vector3(.033,.046,.007),"24292b",.205)
		block(Vector3(0,.031,.069),Vector3(.036,.048,.006),"454b4b",.205)
	else:
		block(Vector3(0,.06,0),Vector3(.024,.12,.036),"454b4b")
		block(Vector3(0,.005,0),Vector3(.032,.01,.043),"202426")
		block(Vector3(0,.118,0),Vector3(.016,.011,.03),"a07344")
		for sign_ in [-1.,1.]:
			block(Vector3(.011*sign_,.121,0),Vector3(.004,.012,.023),"252b2c")
			for i in 6:
				block(Vector3(.012*sign_,.026+.014*i,0),Vector3(.002,.005,.005),"212628")
	finish("Mag1")

func carton(id):
	var tint={"ammo9":"c8914e","buck12":"a54032","slug12":"43715d","bird12":"456887"}[id]
	block(Vector3(0,.042,0),Vector3(.106,.084,.062),"cab995")
	block(Vector3(0,.051,0),Vector3(.108,.043,.064),tint)
	for z in [-.033,.033]:
		block(Vector3(0,.051,z),Vector3(.075,.021,.002),"e1d5b0")
		var count={"ammo9":2,"buck12":3,"slug12":1,"bird12":5}[id]
		for i in count:
			block(Vector3((i-(count-1)*.5)*.012,.051,z*1.04),Vector3(.007,.013,.001),"2c3330")
	for i in 3:
		for j in 2:
			var p=Vector3((i-1)*.029,.087,(j-.5)*.028)
			rod(p,.012,.024,tint)
			rod(p+Vector3.UP*.015,.0128,.008,"cf9a57")
			rod(p+Vector3.UP*.019,.005,.002,"7e6443")
	finish("Carton")

# Fit a matched pair of barrels to the existing break-action animation.
# The imported barrel and shell are aligned on their local X axis.
func twin_barrels(ob):
	for name in ["##sosgStock_0","##Shells_0"]:
		var first=ob.find_child(name,true,false)
		var second=first.duplicate()
		second.name="##Shells_1" if name=="##Shells_0" else "##sosgStock_twin"
		first.get_parent().add_child(second)
		var b=first.get_aabb()
		var tr=first.transform
		var stretch=1.51 if name=="##sosgStock_0" else 1.
		var scale_=Vector3(stretch,.86,.86)
		var pivot=Vector3(b.position.x,b.get_center().y,0.)
		for sign_ in [-1.,1.]:
			var piece_=first if sign_<0. else second
			piece_.transform=tr*Transform3D(Basis.from_scale(scale_),pivot-pivot*scale_+Vector3(0.,0.,sign_*.964))
		if name=="##sosgStock_0":
			# A central rib and brass front bead leave a single sight picture.
			var end=b.position.x+b.size.x*stretch
			for j in 2:
				var rib=MeshInstance3D.new()
				rib.name="sosgStock_Bead" if j else "sosgStock_Rib"
				first.get_parent().add_child(rib)
				var box=BoxMesh.new()
				box.size=Vector3(.25,.22,.17) if j else Vector3(end-b.position.x,.24,.50)
				var steel=StandardMaterial3D.new()
				steel.albedo_color=Color("d9a34e" if j else "393d3f")
				box.material=steel;rib.mesh=box
				rib.transform=tr*Transform3D(Basis.IDENTITY,Vector3(end-.44 if j else (end+b.position.x)*.5,6.46 if j else 6.23,0.))
	var body=ob.find_child("Receiver",true,false)
	body.scale.z*=1.33
	var fore=ob.find_child("##sosgStock_1",true,false)
	fore.scale.z*=1.26
