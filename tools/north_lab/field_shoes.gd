extends RefCounted
# The laced high top and canvas runner have a left and right last per
# survivor. The item in hand, on a shelf and in the pack is the same pair.
const Fit=preload("res://field_apparel.gd")
const Stores=preload("res://stores.gd")
const MODELS=["boots","sneakers"]

static func make(z):
	var model=preload("res://visage.gd").read_shape("field_lasts")
	var names={}
	for i in model.get_surface_count():names[model.surface_get_material(i).resource_name]=i
	for id in MODELS:
		var mat=StandardMaterial3D.new()
		mat.resource_name="OiledNubuck" if id=="boots" else "CourtCanvas"
		mat.albedo_texture=Fit.cloth(id)
		mat.normal_texture=Fit.cloth(id+"_na")
		mat.roughness_texture=mat.normal_texture
		mat.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		mat.normal_enabled=true
		mat.normal_scale=.69 if id=="boots" else .83
		mat.metallic_specular=.348
		mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		mat.texture_repeat=false
		var lacing=preload("res://shoe_lining.gd").new()
		mat.vertex_color_use_as_albedo=true
		mat.vertex_color_is_srgb=true
		var pair=[]
		pair.resize(Mesh.ARRAY_MAX)
		for variant in ["_M","_F"]:
			for side in ["_L","_R"]:
				var a=model.surface_get_arrays(names[id+variant+side])
				a=lacing.finish(a,id=="boots",side=="_R")
				var single=ArrayMesh.new()
				single.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
				single.surface_set_material(0,mat)
				Stores.finish(z,id+("" if variant=="_M" else variant)+side,single)
				if variant!="_M":continue
				var p=a[Mesh.ARRAY_VERTEX]
				var offset=(.078 if id=="boots" else .076)*(1. if side=="_L" else -1.)
				for i in p.size():p[i].x+=offset
				a[Mesh.ARRAY_VERTEX]=p
				var base=pair[Mesh.ARRAY_VERTEX].size() if pair[Mesh.ARRAY_VERTEX]!=null else 0
				var idx=a[Mesh.ARRAY_INDEX]
				for j in idx.size():idx[j]+=base
				a[Mesh.ARRAY_INDEX]=idx
				for k in Mesh.ARRAY_MAX:
					if a[k]==null:continue
					if pair[k]==null:pair[k]=a[k]
					else:pair[k].append_array(a[k])
		var soles=ArrayMesh.new()
		soles.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,pair)
		soles.surface_set_material(0,mat)
		Stores.finish(z,id,soles)
