extends "res://verify_field_route.gd"
const Index=preload("res://skin_checks.gd")
const Swatch=preload("res://starter_palette.gd")

func alive(key):
	return g.skin.get_active_material(Index.surface(g.skin,key))

func prop(key):
	var node=g.item(key,g.pawn,Vector3.ZERO,g.WORLD[key][3])
	var cloth=node.find_children("*","MeshInstance3D",true,false)[0].get_active_material(0)
	node.free()
	return cloth

func run():
	await start("lite","dyes")
	var who=g.identity
	var closet=g.encounter.remains.wardrobe
	var scavenged=""
	for id in closet.catalog:
		if closet.catalog[id].form=="sneakers":
			scavenged=id
			break
	t.check(scavenged!="","other sneakers available")
	if scavenged:closet.materialize(scavenged)
	var cards={}
	var pairs={}
	var lowers={}
	for sex in 2:
		who.fitted=true
		who.use_style(who.choose(sex))
		g.actor_change()
		for coat in 6:
			for design in 6:
				var tag=" %d/%d/%d"%[sex,coat,design]
				var style=who.style
				style.coat=coat
				style.outfit=design
				who.use_style(style)
				g.refresh()
				var cut=alive("Shorts")
				t.check(cut.get_shader_parameter("garment")==2 and cut.get_shader_parameter("anatomical")==4 and cut.get_shader_parameter("outfit")==design,"shorts pattern"+tag)
				var folded=prop("trousers")
				t.check(folded.get_shader_parameter("outfit")==design and folded.get_shader_parameter("garment")==2,"folded pattern"+tag)
				var pair=prop("shoes")
				var accent=Swatch.shoe_id(style)
				var fresh=g.kit.upper
				t.check(fresh!=pair and fresh.get_meta("accent")==accent and pair.get_meta("accent")==accent and fresh.detail_albedo==pair.detail_albedo,"court overlay"+tag)
				t.check(fresh.detail_enabled==(accent!=0) and (not accent or pair.detail_albedo.get_image().has_mipmaps()),"runner mips"+tag)
				for shoe in g.kit.soles_on_rig.sneakers:
					t.check(shoe.visible and shoe.get_node("Body").get_active_material(0)==fresh,"left/right foot"+tag)
				var cell=[coat*6+design,36+design,42+accent]
				for k in 3:
					var id=["shirt","trousers","shoes"][k]
					var tex=g.ui.icon_for(id)
					var pixel=tex.get_image()
					var size=pixel.get_used_rect().size
					t.check(tex.resource_name.ends_with("_%02d"%cell[k]) and pixel.get_size()==Vector2i(72,72) and size.x>=28 and size.y>=26 and pixel.get_pixel(0,0).a==0.,"card "+id+tag)
					cards[tex]=true
				if sex==0 and coat==0:
					pairs[hash(g.ui.icon_for("shoes").get_image().get_data())]=true
					lowers[hash(g.ui.icon_for("trousers").get_image().get_data())]=true
		var cut_test=who.style.duplicate()
		cut_test.coat=4
		cut_test.outfit=2
		who.use_style(cut_test)
		g.refresh()
		var stock=prop("shoes")
		var condition=g.kit.soles.shoes
		var leg=alive("Shorts")
		var filter=leg.get_shader_parameter("outfit")
		var dry=g.kit.upper.albedo_color
		g.kit.wet.shoes=100.
		g.kit.wet.trousers=100.
		g.refresh()
		t.check(g.kit.upper.albedo_color.get_luminance()<dry.get_luminance() and alive("Shorts").get_shader_parameter("cloth_water")==1.,"wet shoes and fabric")
		t.check(alive("Shorts").get_shader_parameter("outfit")==filter and g.kit.soles.shoes==condition and stock.albedo_color==Color.WHITE,"wetness independent of pattern and sole wear")
		g.kit.wet.shoes=.0
		g.kit.wet.trousers=.0
		t.check(g.kit.relocate("boots","feet"),"change footwear")
		g.refresh()
		t.check(g.kit.upper!=stock and not g.kit.upper.detail_enabled and prop("shoes")==stock,"nubuck clean")
		t.check(g.kit.relocate("shoes","feet"),"restore runners")
		g.slots.boots="world"
		g.refresh()
		t.check(g.kit.upper.detail_albedo==stock.detail_albedo,"dye restored")
		if scavenged:
			t.check(g.ui.icon_for(scavenged)==g.ui.original_card("item_sneakers") and prop(scavenged)!=stock and not prop(scavenged).detail_enabled,"scavenged shoes stay independent")
			g.slots[scavenged]="p2"
			t.check(g.kit.relocate(scavenged,"feet"),"put on found pair")
			g.refresh()
			t.check(not g.kit.upper.detail_enabled and stock.detail_enabled,"stock does not stain a found pair")
			t.check(g.kit.relocate("shoes","feet"),"rewear starter pair")
			g.refresh()
			t.check(g.kit.upper.detail_enabled and g.kit.upper.detail_albedo==stock.detail_albedo,"starter dye restored")
	t.check(cards.size()==48 and pairs.size()==6 and lowers.size()==6,"48 cards, six distinct runner and six distinct shorts renders")
	end()
