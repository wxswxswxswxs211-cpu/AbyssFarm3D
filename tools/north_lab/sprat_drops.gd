extends MeshInstance3D

func _init():
	var geo=SurfaceTool.new()
	var rng=RandomNumberGenerator.new()
	rng.seed=7707
	geo.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 27:
		var angle=rng.randf()*TAU
		var velocity=Vector2.from_angle(angle)
		var impulse=Vector2(rng.randf_range(.35,1.08),rng.randf())
		var r=rng.randf_range(.005,.017)
		for j in 4:
			var a=Vector3.BACK.rotated(Vector3.UP,j*PI*.5)*r
			var b=Vector3.BACK.rotated(Vector3.UP,(j+1)*PI*.5)*r
			for side in [-1.,1.]:
				var tip=side*Vector3.UP*r*1.14
				geo.set_normal((b-a).cross(tip-a).normalized()*side)
				geo.set_uv(velocity);geo.set_uv2(impulse)
				for pt in [a,b,tip]:geo.add_vertex(pt)
	mesh=geo.commit()
	var coat=ShaderMaterial.new()
	coat.shader=preload("res://sprat_drops.gdshader")
	material_override=coat
	extra_cull_margin=2.
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hide()

func kick(point,n,body):
	position=point
	rotation.y=atan2(n.x,n.y)
	material_override.set_shader_parameter("size",body*1.6)
	advance(.011)

func advance(t):
	visible=t<.66
	if visible:material_override.set_shader_parameter("tick",t)
