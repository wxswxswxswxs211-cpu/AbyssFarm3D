extends RefCounted
# Keep the six outfits and their six dyes on the existing survivor record.
# The lower has its own panel artwork and the runners share the accent.
const CARDS={"item_fold_tee":0,"item_fold_pants":6,"item_sneakers":7}
const RUNNERS=["","495a69","955446","2e383f","837057","5f6a50"]
const ORIGINAL="lace_stock"
static var overlays:Dictionary={}
static var tickets:Dictionary={}
static var strip:Image

static func shoe_id(style):
	return (int(style.coat)+5*int(style.outfit))%6

# UVs of the court last in the pattern's native 768 px layout. Restrict
# the dye to the woven upper. Don't tint the lace geometry, the eyelets,
# green grip tread, heel counter or rubber sidewall. The overlay is small
# enough to construct once per colour and reuse on either last.
static func canvas(index:int)->Texture2D:
	if overlays.has(index):return overlays[index]
	var layer=Image.create_empty(256,256,false,Image.FORMAT_RGBA8)
	layer.fill(Color.WHITE)
	var pigment=Color(RUNNERS[index])
	for j in range(117,240):
		var v=j*3.+1.
		for i in range(30,222):
			var u=i*3.+1.
			var x=absf(u-379.)
			var cap=1.-smoothstep(16.,29.,absf(v-652.+x*.173))
			var peak=640.-x*.18
			var toe=smoothstep(peak-.9,peak+1.,v)
			var tongue=1.-smoothstep(48.,57.,x+.18*(v-412.))
			var edge=absf(x-86.+(v-438.)*.261)
			var rim=1.-smoothstep(4.,7.,edge)
			var crest=1.-smoothstep(2.,4.,absf(v-peak+5.))
			var cloth=smoothstep(371.,386.,v+5.*sin(u*.026))
			cloth*=1.-smoothstep(685.,729.,v+x*.193)
			cloth*=1.-smoothstep(158.,222.,x+.29*(v-570.))
			cloth*=1.-smoothstep(1.06,1.22,(v-386.)/140.)*tongue*.69
			var col=pigment.lightened(.21*tongue+.042*cap)
			var toe_colour=pigment.lightened(.1) if index in [1,3,5] else Color("d6d1bb")
			col=col.lerp(toe_colour,toe)
			col=col.lerp(Color("e4dece"),maxf(rim*.86,crest*.65))
			if index==4:col=col.lerp(Color("b28558"),.38*cap)
			layer.set_pixel(i,j,Color.WHITE.lerp(col,cloth))
	layer.generate_mipmaps()
	var atlas=ImageTexture.create_from_image(layer)
	atlas.resource_name="Court_%d"%index
	overlays[index]=atlas
	return atlas

static func dye_canvas(mat:StandardMaterial3D,index:int):
	if mat.get_meta("accent",-1)==index:return
	mat.detail_enabled=index!=0
	mat.detail_blend_mode=BaseMaterial3D.BLEND_MODE_MUL
	mat.detail_albedo=canvas(index) if index else null
	mat.set_meta("accent",index)

static func stock(source,body:MeshInstance3D):
	# Shared by all representations of this one pair. A different pair
	# scavenged from the street continues to use its own undyed material.
	if not source.has_meta(ORIGINAL):
		source.set_meta(ORIGINAL,body.mesh.surface_get_material(0).duplicate())
	body.material_override=source.get_meta(ORIGINAL)

static func card(name,style):
	if name not in CARDS:return null
	var row=CARDS[name]
	var column=int(style.outfit)
	if row==0:row=int(style.coat)
	if row==7:column=shoe_id(style)
	var cell=row*6+column
	if not tickets.has(cell):
		if not strip:
			strip=Image.load_from_file("res://finishes/starter_sheet.png")
			assert(strip and strip.get_size()==Vector2i(432,576))
		var square=strip.get_region(Rect2i(72*column,72*row,72,72))
		var plate=ImageTexture.create_from_image(square)
		plate.resource_name=name+"_%02d"%cell
		tickets[cell]=plate
	return tickets[cell]
