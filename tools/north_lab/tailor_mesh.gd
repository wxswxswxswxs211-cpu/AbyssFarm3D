extends "res://field_mesh.gd"
# The millimetre measurements include partly folded sleeves, pockets,
# ribbing and soles. Keep the contact edges and shelf heights stable.
const TOPS=["fold_blue","fold_green","fold_red","fold_pants"]
const Palette=preload("res://starter_palette.gd")
const PAIR=["boots","sneakers","wraps"]
const STOCK=TOPS+PAIR+["mitts","watchcap","ruck","GasMask"]

# Leave all saved and gameplay keys intact. Art aliases separate items
# of different weight and warmth in the world, hands and UI.
const EXTRA=["fold_tee","fold_winter","mitt_linen"]
const GOODS=STOCK+EXTRA
static func artwork(id,kind):
	if id=="shirt":return "fold_tee"
	if id=="winter_pants" or (kind=="fold_pants" and id.begins_with("wear_")):return "fold_winter"
	if kind=="mitts" and id!="glove":return "mitt_linen"
	return kind

static func sync(g):
	var source=g.zone.materials
	if source.has_meta(Palette.ORIGINAL):
		Palette.dye_canvas(source.get_meta(Palette.ORIGINAL),Palette.shoe_id(g.identity.style) if g.identity.fitted else 0)
	var variant=int(g.looks.profile().shirt)
	for key in ["fold_tee","fold_pants"]:
		if not source.has_meta(key):continue
		var lower=key=="fold_pants"
		var cloth=source.get_meta(key)
		var color=Color((g.looks.BOTTOM if lower else g.looks.TOP)[variant])
		cloth.set_shader_parameter("stock_colour",g.identity.cloth_tint(color,lower))
		cloth.set_shader_parameter("outfit",g.identity.style.outfit if g.identity.fitted else 0)

func build(z):
	z.materials.load_pair("tailor")
	cloth=StandardMaterial3D.new()
	cloth.vertex_color_use_as_albedo=true
	cloth.vertex_color_is_srgb=true
	cloth.resource_name="NorthWeave"
	cloth.albedo_texture=z.materials.pigments.tailor
	cloth.normal_texture=z.materials.grain.tailor
	cloth.normal_enabled=true
	cloth.normal_scale=.628
	cloth.roughness_texture=cloth.normal_texture
	cloth.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	cloth.metallic_specular=.328
	cloth.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	cloth.texture_repeat=false
	preload("res://knit_cap.gd").new().build(z)
	preload("res://stores.gd").clothes(z)
	preload("res://field_shoes.gd").make(z)
	preload("res://uniforms.gd").new().prepare_batch(z,cloth)
	preload("res://riding_fold.gd").new().riders(z,cloth)
