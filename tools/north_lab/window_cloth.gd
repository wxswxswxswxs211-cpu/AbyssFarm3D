extends RefCounted
# A pair of folded curtains in one draw. The cloth falls in the XY plane
# at the front of the room. Narrow pleats meet the tie before widening at the hem.
var fabrics={}
var shapes={}

func weave(z,tint):
	if not fabrics.has(tint):
		var cloth=z.surf(tint,"linen").duplicate()
		cloth.cull_mode=BaseMaterial3D.CULL_DISABLED
		cloth.vertex_color_use_as_albedo=true
		cloth.vertex_color_is_srgb=true
		fabrics[tint]=cloth
	return fabrics[tint]

func sew(w,h,style):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Drop, gather, pigment. Double stitched bands are woven into the cloth.
	var rows=[[0.,.85,.81],[.048,.99,.91],[.063,1.,.72],[.077,1.,1.],[.361,.86,.98],[.637,.418,.96],[.655,.365,.56],[.679,.354,.53],[.701,.403,.98],[.884,.674,1.],[.919,.691,.61],[.932,.697,.93],[.943,.706,.64],[.961,.72,.98],[1.,.734,.89]]
	var count=21
	for side in [-1.,1.]:
		var start=0 if side<0. else (count+1)*rows.size()
		var width=clampf(w*.254,.338,.604)
		if style==1 and side<0.:width*=1.28
		if style==2 and side>0.:width*=.71
		for j in rows.size():
			var drop=rows[j][0]
			var bunch=lerpf(rows[j][1],1.,.819) if style==2 else rows[j][1]
			var off=sin(drop*PI)*.028
			for i in count+1:
				var u=float(i)/count
				var wave=TAU*(3.62*u+.083*sin(5.*drop+u)+side*.043)
				var x=side*(w*.5+.078-u*bunch*width+off)
				var y=-h*drop+drop*drop*(.008*cos(wave)+.019*u*u)
				var d=.047*sin(wave)*bunch-.053*sin(u*PI)-off*.56
				var shade=(.824+.123*sin(wave+.18))*rows[j][2]
				var pigment=Color(shade,shade,shade)
				st.set_color(pigment)
				st.set_uv(Vector2(u,drop))
				st.add_vertex(Vector3(x,y,d))
				if i*j==0:continue
				var k=start+j*(count+1)+i
				var a=k-count-2
				var b=k-count-1
				for ix in ([a,k,b,a,k-1,k] if side<0. else [a,b,k,a,k,k-1]):st.add_index(ix)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()

func hang(z,p,where:Vector3,w,h,tint,style):
	var pole=z.surf("54493a","steel")
	var end=z.surf("b29057","zinc")
	p.box(where+Vector3(0.,.018,0.),Vector3(w+.36,.033,.031),pole)
	for a in [-1.,1.]:
		var x=a*(w*.5+.144)
		p.box(where+Vector3(x,.016,.064),Vector3(.035,.041,.153),pole)
		p.box(where+Vector3(x+a*.067,.018,0.),Vector3(.068,.058,.056),end)
		for i in 4:
			p.box(where+Vector3(x-a*(.066+.109*i),-.012,-.008),Vector3(.033,.09,.039),end)
	var key=Vector3(w,h,float(style))
	if not shapes.has(key):shapes[key]=sew(w,h,style)
	var panel=MeshInstance3D.new()
	panel.mesh=shapes[key]
	panel.name="GatheredLinen"
	panel.material_override=weave(z,tint)
	panel.position=where
	panel.visibility_range_end=63.
	p.add_child(panel)
