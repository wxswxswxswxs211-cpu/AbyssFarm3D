extends RefCounted
const FaceParts=preload("res://face_parts.gd")
# Only the authored carbine gets a private camera mesh. The pickup, preview and
# shoulder models continue to use their original shared resources.
var materials=[]
var shader=Shader.new()
const Shell=preload("res://grasp_shell.gd")

func setup(g):
	materials.clear()
	shader.code="""shader_type spatial;
	render_mode cull_disabled;
	uniform sampler2D tex:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
	uniform vec3 base:source_color;
	uniform vec3 tone:source_color;
	uniform vec3 glove:source_color;
	uniform vec3 sleeve:source_color;
	uniform bool long_sleeve;
	uniform bool covered;
	uniform bool linen;
	uniform bool woodland;
	uniform float dye_seed;
	uniform float reference;
	"""+preload("res://issued_fabric.gd").WEAVE+FaceParts.INK_SHADER+preload("res://arm_finish.gd").SURFACE+"""
	void vertex() {
		// Extend the shoulder beyond the near plane.
		vec3 extend=vec3(0.,-.34,.52)*smoothstep(.14,1.,COLOR.r);
		if(covered) VERTEX+=NORMAL*.002*smoothstep(.09,.32,COLOR.g);
		VERTEX+=(inverse(MODELVIEW_MATRIX)*vec4(extend,0.)).xyz;
	}
	void fragment() {
		float cuff=covered?smoothstep(.18,.24,COLOR.g):0.;
		float lum=dot(texture(tex,UV).rgb,vec3(.299,.587,.114));
		float weave=clamp(lum/reference,.78,1.22)-1.;
		vec3 limb=vec3(UV2,COLOR.a-.25);
		float aa=clamp(length(fwidth(limb))*461.,.77,5.);
		vec3 skin=dermis(base*tone,limb,aa);
		if(tattoo>0 && !long_sleeve)skin=sleeve_ink(skin,UV2,limb.z);
		vec3 cloth=handwear(glove,limb,aa,linen)*(1.+.31*weave);
		if(long_sleeve){
			vec3 textile=work_cuff(sleeve,limb,aa)*(1.+.19*weave);
			if(woodland)textile=forest_print(limb,dye_seed,0.)*(.85+.18*weave);
			skin=covered?textile:mix(textile,skin,smoothstep(.12,.21,COLOR.g));
		}
		ALBEDO=mix(skin,cloth,cuff);
		ROUGHNESS=mix(long_sleeve?.96:.858,linen?.95:.81,cuff);
		float exposed=long_sleeve?(covered?0.:smoothstep(.12,.21,COLOR.g)):1.-cuff;
		SPECULAR=.5;
		skin_detail(limb,VERTEX,exposed,ALBEDO,NORMAL,ROUGHNESS,SPECULAR);
	}"""
	_prepare(g.guns.views[0].find_child("Hand_Mesh",true,false))
	update(g)

func update(g):
	if materials.is_empty():return
	var tone=Color(g.identity.SKINS[g.identity.style.skin]) if g.identity.fitted else Color.WHITE
	var hands=g.kit.equipped("hands")
	# Same base colours as survivor.dress_limbs() and tailor.garments().
	var fabric=Color(g.kit.hand_dye(hands))
	var top=g.encounter.remains.wardrobe.catalog.get(g.kit.equipped("top"))
	var sleeve=Color(g.kit.coat_color().to_html(false))
	if not top:sleeve=g.identity.cloth_tint(sleeve)
	for mat in materials:
		mat.set_shader_parameter("base",Color("bd896e"))
		mat.set_shader_parameter("tone",tone)
		mat.set_shader_parameter("covered",hands!="")
		mat.set_shader_parameter("linen",hands!="" and not g.kit.protective_hands(hands))
		mat.set_shader_parameter("woodland",top!=null and top.job==8)
		mat.set_shader_parameter("dye_seed",top.hue if top else .0)
		mat.set_shader_parameter("glove",fabric)
		mat.set_shader_parameter("long_sleeve",g.kit.coat_worn())
		mat.set_shader_parameter("tattoo",g.identity.style.tattoo if g.identity.fitted else 0)
		mat.set_shader_parameter("sleeve",sleeve)

func _prepare(arm:MeshInstance3D):
	var source=arm.mesh
	var copy=ArrayMesh.new()
	for i in source.get_surface_count():
		var src=source.surface_get_material(i)
		if not src is BaseMaterial3D or not src.albedo_texture:return
		var portion=2 if src.resource_name=="Glove_D" else 1
		var arrays=Shell.new().make(arm,false,portion)
		var mat=ShaderMaterial.new()
		mat.shader=shader
		preload("res://skin_fields.gd").bind(mat)
		mat.set_shader_parameter("tex",src.albedo_texture)
		mat.set_shader_parameter("reference",.045 if portion!=1 else .35)
		copy.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		copy.surface_set_material(i,mat)
		materials.append(mat)
	preload("res://rifle_grip.gd").new().attach(arm.get_node(arm.skeleton))
	arm.mesh=copy
	arm.material_override=null
