extends RefCounted

const NAMES=["贴头寸发","侧分碎发","侧分齐肩","低马尾","斜分短发","中分短发","齐耳波波","高发髻","长辫","层次长发"]
const SHADES=["302823","583f31","211d1e","322019","2d201a","26201e","261f1e","2d1d18","41281c","492d24"]
const PIGMENTS=["","201c1d","312520","452d22","573c2d","64472f","483e33","775e47"]
static var cuts:Dictionary={}
static var weave:Shader
static var silk:Shader
const DEPTHS=[.00142,.00428]
static var atlas:Dictionary={}
static var shadows:Array=[]
static var masks:Dictionary={}

# The two channels correspond to the short and fully grown guide positions.
# Only the chosen cut and head frame need texture memory.
static func shadow_for(cut:int,woman:bool,second:int)->Texture2D:
	var key=cut*4+int(woman)+2*second
	if masks.has(key):return masks[key]
	if not shadows:
		var packet=JSON.parse_string(FileAccess.get_file_as_string("res://hair_penumbra.json"))
		assert(packet.width==160 and packet.height==80 and packet.fields.size()==40)
		shadows=packet.fields
	var encoded=Marshalls.base64_to_raw(shadows[key])
	var raw=encoded.decompress(160*80*2,FileAccess.COMPRESSION_DEFLATE)
	assert(raw.size()==160*80*2)
	var image=Image.create_from_data(160,80,false,Image.FORMAT_RG8,raw)
	image.generate_mipmaps()
	masks[key]=ImageTexture.create_from_image(image)
	return masks[key]

static func tone(cut:int,dye:int=0)->Color:
	return Color(PIGMENTS[dye] if dye else SHADES[cut])

static func prepare():
	if weave!=null:return
	var fields=JSON.parse_string(FileAccess.get_file_as_string("res://hair_contact.json"))
	assert(fields.width==104 and fields.height==53 and is_equal_approx(fields.phi,2.76))
	var arc=Marshalls.base64_to_raw(fields.line)
	assert(arc.size()==1024)
	var border=Image.create_from_data(512,1,false,Image.FORMAT_RH,arc)
	atlas.line=ImageTexture.create_from_image(border)
	atlas.roots=[]
	for stamp in fields.targets:
		var bytes=Marshalls.base64_to_raw(stamp)
		assert(bytes.size()==104*53*2)
		var im=Image.create_from_data(104,53,false,Image.FORMAT_RH,bytes)
		atlas.roots.append(ImageTexture.create_from_image(im))
	weave=Shader.new()
	weave.code=FileAccess.get_file_as_string("res://strand.gdshader")
	silk=Shader.new()
	silk.code=weave.code.replace("shader_type spatial;","shader_type spatial;\n#define EDGE_FIBRES")
	var dds=Image.new()
	var data=FileAccess.get_file_as_bytes("res://finishes/combed.dds")
	if dds.load_dds_from_buffer(data)!=OK or not dds.has_mipmaps():
		push_error("Invalid strand coverage")
		return
	if not OS.has_feature("bptc") and dds.decompress()!=OK:
		push_error("Unable to expand strand coverage")
		return
	atlas.combed=ImageTexture.create_from_image(dds)
	for suffix in ["ca","nohq","smdi"]:
		var image=Image.load_from_file("res://finishes/locks_"+suffix+".png")
		image.generate_mipmaps()
		atlas[suffix]=ImageTexture.create_from_image(image)

static func pigment(inside:bool,color:Color,fine=false)->ShaderMaterial:
	var dye=ShaderMaterial.new()
	dye.shader=silk if fine else weave
	dye.set_shader_parameter("root_field",atlas.roots[0])
	dye.set_shader_parameter("comb_plate",atlas.combed)
	if fine:dye.render_priority=2
	dye.set_shader_parameter("strands",atlas.ca)
	dye.set_shader_parameter("grain",atlas.nohq)
	dye.set_shader_parameter("sheen",atlas.smdi)
	dye.set_shader_parameter("fibre",color)
	dye.set_shader_parameter("inside",inside)
	dye.set_shader_parameter("covered",false)
	dye.set_shader_parameter("maturity",0.)
	return dye

# The coarsest opaque tier represents many more fibres per triangle.
# Give its retained points a separate UV interval so it can cover the
# same projected area. Doing this after import avoids relying on unused
# vertices in a glTF accessor surviving mesh optimization.
static func reserve_tips(data:Array,poses:Array,stream:PackedInt32Array):
	var start=data[Mesh.ARRAY_VERTEX].size()
	var slots=PackedInt32Array()
	slots.resize(start)
	var chosen=PackedInt32Array()
	for i in stream.size():
		var point=stream[i]
		if slots[point]==0:
			slots[point]=start+chosen.size()
			chosen.append(point)
		stream[i]=slots[point]
	var total=start+chosen.size()
	for surface in [data]+poses:
		for k in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2,Mesh.ARRAY_COLOR]:
			if surface[k]==null:continue
			var values=surface[k]
			var step=4 if k==Mesh.ARRAY_TANGENT else 1
			values.resize(total*step)
			if step==1:
				for i in chosen.size():values[start+i]=values[chosen[i]]
			else:
				for i in chosen.size():
					for w in 4:values[(start+i)*4+w]=values[chosen[i]*4+w]
			surface[k]=values
	var tex=data[Mesh.ARRAY_TEX_UV]
	for i in range(start,total):tex[i].y+=1.
	data[Mesh.ARRAY_TEX_UV]=tex

# Keep the same two blend poses for all three distances. The in-file
# arrays address the exported vertices directly, with Godot winding.
static func fitted(id:String)->ArrayMesh:
	var source=preload("res://visage.gd").read_shape(id)
	var index=source.get_meta("extras")
	var model=ArrayMesh.new()
	model.resource_name=id
	model.blend_shape_mode=source.blend_shape_mode
	model.add_blend_shape("Mira")
	var counts=[]
	var valid=source.get_blend_shape_count()==1 and source.get_surface_count()==2
	for k in source.get_surface_count():
		var a=source.surface_get_arrays(k)
		var sizes=[a[Mesh.ARRAY_INDEX].size()/3]
		var lower={}
		assert(a[0].size()==int(index["points%d"%k]))
		for level in DEPTHS.size():
			var block=index["strand%d%d"%[k,level+1]]
			var stream=Marshalls.base64_to_raw(block[1])
			var layer=stream.decompress(int(block[0]),FileAccess.COMPRESSION_DEFLATE).to_int32_array()
			valid=valid and layer.size()>0 and layer.size()%3==0 and layer.size()<sizes[-1]*3
			if OS.is_debug_build():
				for point in layer:
					if point<0 or point>=a[0].size():valid=false;break
			sizes.append(layer.size()/3)
			lower[DEPTHS[level]]=layer
		var shapes=source.surface_get_blend_shape_arrays(k)
		if k==0 and id!="visage_under" and valid:reserve_tips(a,shapes,lower[DEPTHS[-1]])
		model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,shapes,lower)
		counts.append(sizes)
	if not valid:push_error("Invalid hair distance indices in "+id)
	model.set_meta("triangles",counts)
	return model

static func apply_to(part:MeshInstance3D,key:StringName,value):
	if not part.mesh:return
	for k in part.mesh.get_surface_count():
		part.get_active_material(k).set_shader_parameter(key,value)

static func coat(part:MeshInstance3D,inside:bool,color:Color):
	var layers=[pigment(inside,color,false),pigment(inside,color,true)]
	for k in 2:part.set_surface_override_material(k,layers[k])
	# Retain both RIDs for the lifetime of the render instance. A mesh
	# destructor can query the remaining override as it releases the first.
	part.set_meta("strand_materials",layers)

static func fit_scalp(part:MeshInstance3D,female:bool,second:bool):
	apply_to(part,"head_fit",float(female))
	apply_to(part,"root_field",atlas.roots[int(female)])
	apply_to(part,"second_face",second)

static func tuck(hem:MeshInstance3D,mesh:ArrayMesh,index:int,female:bool,second:=false):
	if hem.mesh!=mesh:
		hem.mesh=mesh
		coat(hem,false,Color(SHADES[index]))
		apply_to(hem,"covered",true)
	hem.set_blend_shape_value(0,float(female))
	fit_scalp(hem,female,second)
	hem.visible=true

static func lock(i:int)->MeshInstance3D:
	var id="visage_under" if i<0 else "visage_cut%d"%i
	if not cuts.has(id):cuts[id]=fitted(id)
	var part=MeshInstance3D.new()
	part.name="InnerHair" if i<0 else "Cut%d"%i
	part.mesh=cuts[id]
	coat(part,i<0,Color(SHADES[maxi(i,0)]))
	part.visible=i<0
	return part

static func attach(hair:Node3D)->MeshInstance3D:
	prepare()
	for i in NAMES.size():hair.add_child(lock(i))
	var under=lock(-1)
	hair.get_parent().add_child(under)
	under.basis=hair.basis
	return under
