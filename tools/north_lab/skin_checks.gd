extends RefCounted

# Run with the actual fitted mesh immediately after each creator selection.
static func run(suite):
	var avatar=suite.g.identity
	var id=avatar.style.id
	if id<2:return
	var exposed=0
	var fabric=0
	var seams_ok=true
	for body in avatar.bound:
		for j in body.mesh.get_surface_count():
			var mat=body.get_active_material(j)
			if not mat is ShaderMaterial:continue
			if mat.get_shader_parameter("uniform_skin"):
				exposed+=body.mesh.surface_get_array_len(j)
				continue
			if not mat.get_shader_parameter("mapped_skin"):
				fabric+=body.mesh.surface_get_array_len(j)
				continue
			var arrays=body.mesh.surface_get_arrays(j)
			var flags=arrays[Mesh.ARRAY_COLOR]
			var tri=arrays[Mesh.ARRAY_INDEX]
			for color in flags:
				if color.r>.5:exposed+=1
				elif color.g<.5:fabric+=1
			for k in range(0,tri.size(),3):
				if flags[tri[k]]!=flags[tri[k+1]] or flags[tri[k]]!=flags[tri[k+2]]:
					seams_ok=false
			if id==27:
				suite.check(flags[0]==Color.BLACK and flags[2]==Color.BLACK and flags[207]==Color.BLACK and flags[29].r>.5 and flags[240].r>.5,"suit, tie and cuffs ignore skin tone, face and fingers respond")
			if id==11:
				if j==0:suite.check(flags[143]==Color.BLACK and flags[144]==Color.BLACK and flags[0].r>.5 and flags[295].r>.5,"hunter trousers keep the original colour, chest and hands respond")
				if j==1:suite.check(not flags.has(Color.RED) and not flags.has(Color.GREEN),"hunter pelt and boots stay untouched")
	var covered=id in [4,8,10,13]
	suite.check(seams_ok and fabric>0 and (exposed==0 if covered else exposed>0),"skin islands respect garment seams for preset "+str(id))
