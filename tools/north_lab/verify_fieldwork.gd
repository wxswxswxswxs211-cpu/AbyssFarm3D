extends "res://verify_hand_room.gd"
# Geometry, UV coverage, age transitions and crossed-hand label checks.
# Run in a new profile on a copy of north_lab.
const Kit=preload("res://field_kit.gd")
const SIZE={
	"chart":Vector3(359,32,250),"logpiece":Vector3(196,411,199),
	"venison":Vector3(205,73,136),"spit":Vector3(126,1130,108),"supper":Vector3(126,1130,108),
	"pole":Vector3(46,1130,47),"skewer":Vector3(46,1130,47),
	"apple":Vector3(85,98,89),"pear":Vector3(96,111,101),"plum":Vector3(55,63,57),"prune":Vector3(61,71,65),
	"MedKit_Gdt":Vector3(450,148,396),"PillBottle_Gdt":Vector3(79,115,71),"gauze":Vector3(148,42,92),
	"pet":Vector3(85,267,89),"flask":Vector3(133,267,90),"scissors":Vector3(71,146,19),"Flashlight":Vector3(52,132,52)
}
var printed={}
var graphics={}

func inspect_surface(mesh,key):
	var arr=mesh.surface_get_arrays(0)
	var v=arr[Mesh.ARRAY_VERTEX];var u=arr[Mesh.ARRAY_TEX_UV]
	var normals=arr[Mesh.ARRAY_NORMAL]
	var index=arr[Mesh.ARRAY_INDEX]
	var material=mesh.surface_get_material(0)
	var name_=key+" "+mesh.resource_name
	var ok=v.size()==u.size() and v.size()==normals.size() and v.size()>8
	var spans=Rect2(u[0],Vector2.ZERO)
	for i in v.size():
		spans=spans.expand(u[i])
		if not v[i].is_finite() or not u[i].is_finite() or not normals[i].is_normalized():ok=false;break
	t.check(ok and u.size()*4==arr[Mesh.ARRAY_TANGENT].size(),name_+" finite mesh and tangent frame")
	var valid=index.size()>0 and index.size()%3==0
	for i in range(0,index.size(),3):
		var a=v[index[i]];var b=v[index[i+1]];var c=v[index[i+2]]
		if (b-a).cross(c-a).length_squared()<.0000000000000001:
			valid=false;break
	t.check(valid,name_+" no collapsed triangles")
	t.check(spans.position.x>=-.003 and spans.position.y>=-.003 and spans.end.x<=1.001 and spans.end.y<=1.001 and spans.size.x>.16 and spans.size.y>.16,name_+" visible plate "+str(spans))
	t.check(material.resource_name=="Fieldwork" and material.normal_enabled and material.normal_texture==material.roughness_texture and material.roughness_texture_channel==BaseMaterial3D.TEXTURE_CHANNEL_BLUE,name_+" local relief and roughness")
	printed[material]=true

func stock():
	for id in g.WORLD:
		var key=g.WORLD[id][1]
		if key in Kit.STOCK and not graphics.has(key):graphics[key]=id
	t.check(graphics.size()==SIZE.size() and SIZE.size()==18,"all 18 designs have real items")
	for key in Kit.STOCK:
		var n=g.zone.make_asset(key)
		var b=g.zone.bounds(n)
		var size=b.size*1000.
		var ratio=size/SIZE[key]
		print("MEASURE ",key," mm ",size)
		t.check(absf(b.position.y)<.002 and ratio.y>.94 and ratio.y<1.042 and ratio.x>.824 and ratio.x<1.165 and ratio.z>.72 and ratio.z<1.144,"compatible ground envelope "+key)
		var nodes=n.find_children("*","MeshInstance3D",true,false)
		t.check(nodes.size()==1,"compact surfaces "+key)
		for m in nodes:
			inspect_surface(m.mesh,key)
			if key=="chart":
				var print_=m.get_active_material(0).get_shader_parameter("atlas")
				var shape=m.mesh.surface_get_arrays(0)
				var marks=shape[Mesh.ARRAY_TEX_UV2]
				var bounds=Rect2()
				var found=false
				for i in marks.size():
					if floori(marks[i].x)!=25:continue
					var p=shape[0][i]
					var uv=Vector2(.5-p.x/.359,.5-p.z/.25)
					bounds=bounds.expand(uv) if found else Rect2(uv,Vector2.ZERO)
					found=true
				t.check(print_ and print_.get_size()==Vector2(896,624) and print_.get_image().has_mipmaps() and bounds.position.length()<.0001 and bounds.size.is_equal_approx(Vector2.ONE),"continuously printed corners of the foldout")
				printed[print_]=true
		var art=g.ui.icon_for(graphics[key])
		var pic=art.get_image() if art else null
		t.check(art==g.ui.tex("item_"+key) and pic!=null and pic.get_size()==Vector2i(72,72) and pic.get_used_rect().size.x>20,"inventory uses actual model "+key)
		n.free()
	t.check(printed.size()==2,"shared atlas and region map only")
	for paint in printed:
		var source=paint if paint is Texture2D else paint.albedo_texture
		t.check(source.get_image().has_mipmaps(),"mipmaps "+paint.resource_name)

var harvest_shaders={}
func aged_skin(n,key,level):
	var mesh=n.find_children("*","MeshInstance3D",true,false)[0]
	var mat=mesh.get_active_material(0)
	if not mat is ShaderMaterial:return false
	harvest_shaders[mat.shader]=true
	var map=mat.get_shader_parameter("cavities")
	return map and map.resource_name=="Cabinet_"+key and mesh.get_instance_shader_parameter(&"ripeness")==float(level)

func aged(id):
	var wild=g.wild
	wild.ages[id]=.0
	wild.color_fruit(id)
	await equip(id)
	var old_width=g.pov_prop.get_meta("hand_box").size.x
	var previous=g.drops[id].scale
	var heading=.746
	g.placing.placed.attach(g,id,heading,Vector3.UP)
	for pair in [[179.999,0],[180.,1],[359.99,1],[360.,2],[.0,0]]:
		wild.ages[id]=pair[0]
		wild.color_fruit(id)
		var level=pair[1]
		var mark=id+" "+str(level)
		var right=g.pov_prop.get_meta("hand_box")
		var left=g.hand_prop.get_meta("hand_box")
		var size=[1.,.79,.82][level]
		var variety=g.WORLD[id][1]
		t.check(wild.state(id)==level and right.is_equal_approx(left) and is_equal_approx(right.size.x,old_width*size),"same hand size after drying "+mark)
		t.check(is_equal_approx(g.placing.placed.sizes[id].x,right.size.x) and g.drops[id].basis.orthonormalized().is_equal_approx(Basis(Vector3.UP,heading)),"placed size and heading "+mark)
		for n in [g.drops[id],g.hand_prop,g.pov_prop]:t.check(aged_skin(n,variety,level),"consistent peel "+mark)
		if pair[0]==180. or pair[0]==360.:
			g.preview(id)
			g.elapsed=g.anim.get_animation("present").length*.462
			await frame()
			t.check(g.view_item.get_meta("hand_box").is_equal_approx(right) and aged_skin(g.view_item,variety,level),"inspect "+mark)
			await picture(mark.replace(" ","_"))
			g.cancel()
	g.placing.placed.reset(g,id)
	t.check(previous.is_equal_approx(g.drops[id].scale),"fresh replacement "+id)

func run():
	if not OS.get_cmdline_user_args().has("--range") or FileAccess.file_exists("user://tishina_auto.json"):quit(1);return
	photos=album!="" and DisplayServer.get_name()!="headless"
	filter="age_"
	change_scene_to_file("res://review.tscn")
	for i in 10:await physics_frame
	g=current_scene;t.g=g
	g.set_physics_process(false)
	g.first=true
	g.pawn.position=Vector3(0.,.03,2.54)
	g.yaw=0.;g.pawn.rotation.y=.0;g.pitch=-.115
	g.slots.glove="world";g.zone.shift.set_time(800.)
	g.ui.hide()
	fp=grip(g.hand_view)
	field=grip(g.actor)
	stock()
	for key in Kit.FRUITS:await aged(graphics[key])
	t.check(harvest_shaders.size()==1,"one shared shader, independent item ages")
	for key in Kit.STOCK:
		var id=graphics[key]
		await equip(id)
		var original=g.WORLD[id].duplicate(true)
		for label in ["right","left"]:
			paired(key+" "+label)
			t.check(g.pov_prop.global_basis.determinant()>0. and g.hand_prop.global_basis.determinant()>0. and g.WORLD[id]==original,"unmirrored item "+key+" "+label)
			press(KEY_Y)
			await frame()
		t.check(not g.left_hand,"back to primary hand "+key)
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
