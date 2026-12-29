extends RefCounted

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
