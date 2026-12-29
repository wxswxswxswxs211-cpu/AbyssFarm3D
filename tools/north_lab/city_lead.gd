extends RefCounted
# One strip shared by a whole feed. Use a screen-space width for the
# edge coverage, even when the actual cable is less than one pixel across.
static var finish:ShaderMaterial

static func hang(parent,a:Vector3,b:Vector3,sag:float,radius=.012):
	var chord=b-a
	var steps=clampi(ceili(chord.length()*.16),6,19)
	var vertices=PackedVector3Array()
	var axes=PackedVector3Array()
	var uv=PackedVector2Array()
	var ids=PackedInt32Array()
	for j in steps+1:
		var t=float(j)/steps
		var p=a+chord*t-Vector3.UP*(4.*t*(1.-t)*sag)
		var tangent=(chord-Vector3.UP*(4.*(1.-2.*t)*sag)).normalized()
		vertices.append(p);vertices.append(p)
		axes.append(tangent);axes.append(tangent)
		uv.append(Vector2(-1.,radius));uv.append(Vector2(1.,radius))
		if j==0:continue
		var k=j*2
		ids.append_array(PackedInt32Array([k-2,k-1,k,k,k-1,k+1]))
	var fields=[]
	fields.resize(Mesh.ARRAY_MAX)
	fields[Mesh.ARRAY_VERTEX]=vertices
	fields[Mesh.ARRAY_NORMAL]=axes
	fields[Mesh.ARRAY_TEX_UV]=uv
	fields[Mesh.ARRAY_INDEX]=ids
	if not finish:
		finish=ShaderMaterial.new()
		finish.shader=Shader.new()
		finish.shader.code=FileAccess.get_file_as_string("res://city_lead.gdshader")
		finish.render_priority=-6
	var node=MeshInstance3D.new()
	node.mesh=ArrayMesh.new()
	node.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,fields)
	node.name="Cable"
	node.material_override=finish
	node.extra_cull_margin=.51
	node.visibility_range_end=166.
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
