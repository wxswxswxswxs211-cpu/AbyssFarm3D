extends RefCounted
# The camp and all twelve stoves share this one mesh and one material.
# Build narrow, irregular rings so the fire has depth even from directly above.
static func build():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vertex=0
	for i in 23:
		var spark=i>=15
		var angle=i*2.39996
		var dist=.168*sqrt(float(i%15)/15.)
		var center=Vector3(cos(angle)*dist,.035,sin(angle)*dist*.76)
		var height=.014 if spark else .54-dist*1.51+.062*sin(i*3.83)
		var width=.005 if spark else .094-dist*.23
		if spark:center.y=.13
		var profile=[.8,.81] if spark else [.83,1.,.74,.34,.025]
		var sides=4 if spark else 6
		for k in profile.size():
			var v=float(k)/(profile.size()-1)
			var offset=center+Vector3(-center.x*v*.53,v*height,-center.z*v*.48)
			for j in sides:
				var a=TAU*j/sides+angle
				st.set_uv(Vector2((i+.5)/23.,-1. if spark else v))
				st.add_vertex(offset+Vector3(cos(a),0.,sin(a))*width*profile[k])
				if k>0:
					var left=vertex+j
					var right=vertex+(j+1)%sides
					for index in [left-sides,left,right,right,right-sides,left-sides]:st.add_index(index)
			vertex+=sides
	var obj=MeshInstance3D.new()
	obj.mesh=st.commit()
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://hearth_flame.gdshader")
	obj.material_override=mat
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	obj.extra_cull_margin=.2
	return obj
