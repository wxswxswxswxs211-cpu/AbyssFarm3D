extends "res://verify_collar.gd"
# Verify both original bind frames before the pose stack runs. The eight
# combinations reuse the existing 2 mm two-sided cervical clearance scan.
const R=preload("res://riding_pattern.gd")
func _initialize():
	for female in [false,true]:
		var bank=Panels.panels(female)
		var caps=[]
		for origin in 2:caps.append(verify_seat(Face.fetch(female,origin)))
		var forms=[]
		for id in range(1,6):
			var spec=R.make(bank[0],bank,female,id)
			var a=spec[0]
			var title=str(int(female),"/",id)
			var v=a[Mesh.ARRAY_VERTEX]
			var tri=a[Mesh.ARRAY_INDEX]
			var wt=a[Mesh.ARRAY_WEIGHTS]
			var joints=a[Mesh.ARRAY_BONES]
			var correct=true
			var rest=true
			for i in v.size():
				var sum=.0
				for q in 4:
					sum+=wt[i*4+q]
					if wt[i*4+q]<0 or joints[i*4+q] not in range(bank[2].skin.get_bind_count()):correct=false
				if absf(sum-1.)>.001 or not v[i].is_finite():correct=false
				if not a[Mesh.ARRAY_TEX_UV2][i].is_equal_approx(Vector2(v[i].x,v[i].y)):rest=false
			var area=true
			var longest=.0
			for i in range(0,tri.size(),3):
				var p=v[tri[i]]
				var x=v[tri[i+1]]-p
				var y=v[tri[i+2]]-p
				longest=maxf(longest,maxf(x.length(),y.length()))
				if x.cross(y).length_squared()<1.e-17:area=false
			t.check(area and longest<.122,"all faces " +title)
			t.check(correct and rest,"binding, seam space and normalised weights "+title)
			for target in spec[1]:
				t.check(target[Mesh.ARRAY_VERTEX]==v,"locked garment "+title)
			if id==5:continue
			t.check(v not in forms,"distinct tailoring "+title)
			forms.append(v)
			var cloth=raster(v,tri)
			for origin in 2:
				var dx=gap(caps[origin][1],cloth)
				print("NECK ",title,"/",origin," mm ",dx[0]," hits ",dx[1])
				t.check(minf(dx[0].x,dx[0].y)>.25 and mini(dx[1].x,dx[1].y)>W*H*.3,"neck seam clearance "+title+"/"+str(origin))
			for side in ["_l","_r"]:
				var wrist=bank[2].skin.get_bind_pose(bank[2].joints["hand"+side]).affine_inverse().origin
				var joint=bank[2].skin.get_bind_pose(bank[2].joints["lowerarm"+side]).affine_inverse().origin
				var along=wrist.direction_to(joint)
				var count=0
				var angles=[]
				var radial=along.cross(Vector3.UP).normalized()
				var radius=.0
				for q in v:
					if absf((q-wrist).dot(along))<.037 and q.distance_to(wrist)<.08:
						count+=1
						radius=maxf(radius,(q-wrist).slide(along).length())
						angles.append(radial.signed_angle_to((q-wrist).slide(along),along))
				angles.sort()
				var gap_angle=TAU+angles.front()-angles.back()
				for i in range(1,angles.size()):gap_angle=maxf(gap_angle,angles[i]-angles[i-1])
				# Three complete twenty-sided return rings. Check coverage,
				# including the quarter facing into the wrist.
				t.check(count==60 and radius>.024 and radius<.045 and gap_angle<.66,"fitted cuff "+title+side)
	print("RESULT ",t.count," checks, ",t.errors," failures")
	quit(int(t.errors!=0))
