extends RefCounted
# Road garments share the player's fitted skeleton. The numbered cuts are
# also used in the shader, independently of the generated starter colours.
const KEY=["nr_perfecto","nr_race","nr_base","nr_bomber","nr_trail","nr_skin","nr_denim","nr_moto"]
# title, folded height, dry kg, slot, insulation, dye, rain ingress, retained water, care
const PIECES={
	"nr_perfecto":["黑色斜襟皮衣",.108,1.63,"top",.32,"302e2e",.39,.126,"厚牛皮，斜排拉链和按扣翻领。短时挡雨。"],
	"nr_race":["公路骑行夹克",.116,1.46,"top",.265,"302e2d",.54,.158,"肩肘加衬，腰侧透气。背部有反光滚条。"],
	"nr_base":["石墨色紧身速干衣",.054,.237,"top",.092,"413f45",.92,.175,"轻薄排汗，贴身剪裁。可裁成布料。"],
	"nr_bomber":["藏蓝飞行夹克",.123,.83,"top",.356,"303c49",.69,.212,"绗棉内衬，罗纹收口。左臂有工具袋。"],
	"nr_trail":["越野护膝骑行裤",.107,1.05,"legs",.231,"38393b",.51,.188,"膝部加衬，大腿内侧耐磨，裤脚收紧。"],
	"nr_skin":["黑色皮裤",.087,.921,"legs",.214,"302e30",.415,.127,"软皮拼接，外侧双线压缝。短时挡雨。"],
	"nr_denim":["水洗牛仔长裤",.095,.732,"legs",.189,"415571",1.,.353,"斜纹棉布，湿透后偏重。可裁成布料。"],
	"nr_moto":["防摔摩托手套",.059,.193,"hands",.128,"302c2b",.46,.136,"指背护壳，掌心加厚。可保护双手。"]
}
const BOUTIQUE=preload("res://quay_arcade.gd").ENTRY
const HALL=preload("res://showroom.gd")
const TRADE=Vector3(HALL.CENTRE.x,HALL.DECK,HALL.CENTRE.y+28.)
const SITES={
	"nr_black_55":["nr_perfecto",BOUTIQUE+Vector3(.211,.832,4.148)],
	"nr_run_55":["nr_base",BOUTIQUE+Vector3(-.114,.832,5.32)],
	"nr_jeans_55":["nr_denim",BOUTIQUE+Vector3(.483,.832,5.31)],
	"nr_flight_55":["nr_bomber",BOUTIQUE+Vector3(-6.205,.825,10.095)],
	"nr_hide_55":["nr_skin",BOUTIQUE+Vector3(-4.594,.825,10.147)],
	"nr_gauntlet_desk":["nr_moto",TRADE+Vector3(.287,1.076,7.237)],
	"nr_black_dealer":["nr_perfecto",TRADE+Vector3(10.351,.854,7.147)],
	"nr_leathers_dealer":["nr_skin",TRADE+Vector3(9.578,.854,7.115)],
	"nr_blouson_dealer":["nr_race",TRADE+Vector3(8.827,.854,7.185)],
	"nr_trail_dealer":["nr_trail",TRADE+Vector3(8.059,.854,7.116)],
	"nr_gloves_dealer":["nr_moto",TRADE+Vector3(7.243,.854,7.213)]
}
var stock={}

func setup(g):
	for id in SITES:
		var key=SITES[id][0]
		var p=PIECES[key]
		stock[id]=key
		g.kit.add(id,p[0],key,p[1],"world",SITES[id][1],p[3])
		if key in ["nr_base","nr_denim"]:g.kit.cloths.append(id)

func spec(id):
	return PIECES[stock[id]]
func kind(id)->int:
	return KEY.find(stock[id])+1 if id in stock else 0
func mass(g,id):
	var p=spec(id)
	return p[2]*(1.+p[7]*g.kit.wet[id]*.01)
func hint(id):
	return spec(id)[8]

# Migrate the parsed snapshot only. A partial current save never respawns
# a piece which might already be in a vehicle, a pocket or on the body.
func adapt(g,d):
	if d.version==3:return true
	if not d.get("clothes") is Dictionary or not d.clothes.get("wet") is Dictionary:return false
	var wet=d.clothes.wet
	if not d.has("roadwear"):
		# A maintenance-era save already has wear points. Older ones
		# let upkeep.adapt() initialise the complete ledger afterwards.
		var points={}
		if d.has("upkeep"):
			if not d.upkeep is Dictionary or not d.upkeep.get("points") is Dictionary:return false
			points=d.upkeep.points
		for id in stock:
			if id in d.items or id in d.scene.drops or id in wet or id in points:return false
		d.roadwear=1
		for id in stock:
			var p=g.WORLD[id][2]
			d.items[id]="world"
			d.scene.drops[id]=[p.x,p.y,p.z]
			wet[id]=.0
			if d.has("upkeep"):points[id]=g.upkeep.initial[id]
	if d.roadwear!=1:return false
	for id in stock:
		if not id in d.items or not id in wet:return false
		if (d.items[id]=="world")!=(id in d.scene.drops):return false
		if not preload("res://polar_stock.gd").bounded(wet[id],100.):return false
	return true

var shadow:ShaderMaterial

func model(g,id,parent,at,height):
	var ground=parent==g.zone
	# The dealer faces the opposite direction to the harbour boutique.
	var yaw=PI if ground and id.ends_with("_dealer") else .0
	var piece=g.zone.fit(stock[id],parent,at,height,yaw)
	var mesh=piece.get_child(0).get_node("Body")
	mesh.material_override=mesh.material_override.duplicate()
	mesh.material_override.set_shader_parameter("wet_stage",g.kit.stage(id))
	piece.set_meta(&"rider_id",id)
	if ground:contact(piece,g.zone.bounds(piece))
	return piece

func sync(g):
	# Wetness belongs to the individual article. A jacket on the
	# passenger seat cannot stain an identical one on the shop counter.
	for id in stock:
		if id in g.drops:finish_garment(g,g.drops[id],id)
	if g.active in stock:
		for obj in [g.hand_prop,g.pov_prop]:
			if is_instance_valid(obj) and obj.get_meta(&"rider_id","")==g.active:
				finish_garment(g,obj,g.active)

func finish_garment(g,piece,id):
	var level=g.kit.stage(id)
	if piece.get_meta(&"rider_wet",-1)==level:return
	piece.set_meta(&"rider_wet",level)
	piece.get_child(0).get_node("Body").material_override.set_shader_parameter("wet_stage",level)

func contact(piece,bounds):
	# The shelf lights have a very short range and no dynamic shadows.
	# A feathered contact stays inside the item bounds, travelling with
	# a dropped garment. Never place it on a hand or the preview mesh.
	if not shadow:
		shadow=ShaderMaterial.new()
		shadow.shader=Shader.new()
		shadow.shader.code="""
shader_type spatial;
render_mode unshaded,depth_draw_never;
void fragment(){
	vec2 d=abs(2.*UV-1.);
	float r=length(max(d-vec2(.64),vec2(.0)));
	ALBEDO=vec3(.003,.003,.004);
	ALPHA=.54*(1.-smoothstep(.04,.36,r));
}
"""
	var plane=MeshInstance3D.new()
	plane.name="HemContact"
	plane.mesh=PlaneMesh.new()
	plane.mesh.size=Vector2(bounds.size.x,bounds.size.z)*.995
	plane.material_override=shadow
	plane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plane.visibility_range_end=7.4
	plane.position.y=.0031
	piece.add_child(plane)
