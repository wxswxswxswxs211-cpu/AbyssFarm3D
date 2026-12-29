extends SceneTree
# All small industrial markings and job cards on one press sheet, drawn
# at their intended proportions. The scene material handles surface wear.
const Foundry=preload("res://bake_garage.gd")
class ShopPress extends Foundry.Press:
	const BLUE="24495b"
	const BAND="964130"
	const RUBY="882d24"
	const WARM="e6d9bd"
	const TILE="235054"
	const TAR="232c2e"
	const SAND="d7b56d"
	const ECRU="eee2bb"
	func panel(x,y,w,h,base,mark):
		rect(x,y,w,h,base)
		border(x+13,y+13,w-26,h-26,mark,4)
		for dx in [22,w-22]:
			for dy in [22,h-22]:dot(x+dx,y+dy,4,mark)
	func trolley(x,y,id):
		var c=[BLUE,BAND,TAR][id]
		panel(x,y,512,232,WARM,c)
		rect(x+32,y+31,153,170,c)
		shore(x+108,y+81,38,ECRU)
		txt("СЕРИЯ",x+108,y+151,24,ECRU,condensed)
		txt("03–"+["6","8","12"][id],x+108,y+182,30,ECRU,condensed)
		txt(["V6","V8","V12"][id],x+332,y+159,136,c,small,260)
		rect(x+208,y+178,250,7,c)
	func strip(x,y,title,n,base,mark):
		rect(x,y,1536,184,base)
		rect(x+27,y+24,176,136,mark)
		txt(n,x+115,y+132,112,base,small,142)
		txt(title,x+250,y+127,114,mark,small,1212.,0.)
		rect(x+26,y+9,1484,4,mark)
		rect(x+26,y+171,1484,4,mark)
	func scheme(x,y):
		rect(x,y,744,504,BLUE)
		border(x+20,y+20,704,464,WARM,3)
		txt("УЗЕЛ    04 / 32",x+41,y+78,37,WARM,condensed,380.,0.)
		txt("ВИД   Б",x+645,y+84,27,WARM,small,122.)
		rect(x+86,y+107,543,4,WARM)
		for i in 4:
			var u=x+177+i*128
			for r in [40,52]:ring(u,y+232,r,WARM,2.)
			ring(u,y+232,32,WARM,4.)
			for j in 4:dot(u-48+(j%2)*96,y+173+floori(j/2.)*118,5,WARM)
			rect(u-41,y+342,87,12,WARM)
			for dx in [-34,34]:rect(u+dx,y+314,3,74,WARM)
			txt("0"+str(i+1),u,y+268,19,WARM,small)
		border(x+99,y+147,532,166,WARM,3)
		for j in 11:
			rect(x+71+j*58,y+232,32,1,WARM)
		rect(x+96,y+371,536,3,WARM)
		border(x+380,y+416,344,68,WARM,2)
		txt("Б–4 • СЕВЕР",x+552,y+460,31,WARM,condensed)
	func ticket(x,y):
		rect(x,y,376,504,WARM)
		border(x+15,y+15,346,474,TAR,3)
		txt("НАРЯД",x+116,y+76,42,TAR,small)
		txt("№ 2706",x+264,y+76,31,RUBY,condensed)
		for j in 9:
			var h=y+112+34*j
			rect(x+16,h,342,2,TAR)
			if j<8:
				rect(x+111,h,2,34,TAR)
				txt(["БРИГ.","МОД.","СТ.","КОД","КОМП.","№","БЛОК","СРОК"][j],x+64,h+24,18,TAR,small)
			if (j%4)<3:
				for k in 2:
					var start=x+128+76*k
					for l in 6:
						var u=start+l*12
						path([u,h+18+5*sin(l+j),u+9,h+10+5*cos(j*4+l),u+5,h+26,u+12,h+18+5*sin(l+1+j)],BLUE,2)
		for i in [32,36]:ring(x+278,y+419,i,RUBY,2)
		txt("ОТК",x+278,y+425,20,RUBY,small)
		txt("СЕВЕР",x+110,y+449,26,TAR,italic)
	func hoist(x,y):
		panel(x,y,512,272,SAND,TAR)
		txt("1 т",x+142,y+191,156,TAR,small,190)
		rect(x+255,y+32,4,205,TAR)
		txt("ТАЛЬ",x+376,y+103,58,TAR,small)
		rect(x+280,y+126,188,9,TAR)
		txt("Т–10",x+370,y+209,54,TAR,condensed)
	func safety(x,y):
		panel(x,y,464,504,WARM,RUBY)
		rect(x+26,y+26,412,100,RUBY)
		txt("ВНИМАНИЕ",x+232,y+96,61,WARM,small,393)
		fill([x+232,y+145,x+360,y+351,x+104,y+351],TAR)
		fill([x+232,y+167,x+340,y+340,x+124,y+340],OCHRE)
		fill([x+243,y+192,x+194,y+268,x+230,y+268,x+208,y+317,x+272,y+246,x+233,y+246],TAR)
		txt("2 2 0   В",x+232,y+447,66,TAR,small)
	func short_sku(x,y,i):
		panel(x,y,476,118,[WARM,SAND,ECRU,"b6c5bd"][i%4],TAR)
		txt(["СВЕЧИ","КЛЕММЫ","ПРОВОД","ЯКОРЬ","ФИЛЬТРЫ","МЕТИЗЫ","ДЕТАЛИ","ЗАПАС"][i],x+184,y+81,56,TAR,small,295)
		rect(x+342,y+20,4,78,TAR)
		txt("0"+str(i+1),x+401,y+81,55,TAR,condensed)
	func shelf(x,y,n):
		var ink=TAR if n%2 else WARM
		panel(x,y,504,224,["345761","b4b19b","933e31",WARM][n],ink)
		txt(["М–17","К–52","А–03","Ф–09"][n],x+253,y+153,136,ink,small,382.)
	func _draw():
		head.font_names=["Georgia","Times New Roman"]
		head.font_weight=700
		italic.font_names=["Georgia","Times New Roman"]
		italic.font_italic=true
		italic.font_weight=700
		small.font_names=["Bahnschrift","Arial"]
		small.font_weight=720
		condensed.font_names=["Consolas","Courier New"]
		condensed.font_weight=700
		rect(0,0,2048,2048,TAR)
		for j in 3:trolley(512*j,0,j)
		hoist(1536,0)
		strip(0,248,"ЭЛЕКТРОЦЕХ","04",TILE,WARM)
		strip(0,444,"ЗАПЧАСТИ","02",TAR,WARM)
		strip(0,640,"ИНСТРУМЕНТ","01",BAND,WARM)
		panel(1536,280,512,192,TAR,WARM)
		txt("С Е В Е Р",1792,371,66,WARM,small,446)
		txt("Д В И Г А Т Е Л И",1792,431,34,SAND,small)
		panel(1536,488,512,336,SAND,TAR)
		txt("03",1792,748,252,TAR,small)
		scheme(0,832)
		ticket(752,832)
		safety(1136,832)
		for j in 8:short_sku(1608-476*(j%4)-44,1348+128*floori(j/4.),j)
		for j in 4:shelf(j*512,1612,j)
		panel(1608,832,440,504,"506960",WARM)
		shore(1828,1008,116,WARM)
		txt("П Р И Б О Й",1828,1196,58,WARM,small,368)
		txt("СЕРВИС  •  1978",1828,1262,36,WARM,condensed)
		for j in 4:
			var x=j*512
			panel(x,1848,504,200,[BAND,TILE,TAR,BLUE][j],WARM)
			txt(["ОТК","МАСЛО","ПОДЪЁМ","АПТЕЧКА"][j],x+252,1990,102,WARM,small,418.)

func _initialize():call_deferred("run")
func run():
	if DisplayServer.get_name()=="headless":quit(2);return
	var view=SubViewport.new()
	view.size=Vector2i(2048,2048)
	view.transparent_bg=true
	view.msaa_2d=Viewport.MSAA_4X
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var sheet=ShopPress.new()
	sheet.size=view.size
	view.add_child(sheet)
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	var color=view.get_texture().get_image()
	var errors=0
	var paints=[Rect2i(0,0,2048,480),Rect2i(0,512,2048,480),Rect2i(0,1024,2048,496),Rect2i(0,1536,2048,512)]
	for box in paints:
		var source=color.get_region(box)
		if source.detect_alpha()==Image.ALPHA_NONE and source.get_used_rect().size==box.size:
			print("PASS  complete print ",box)
		else:
			print("FAIL  unprinted edge ",box)
			errors+=1
	view.free()
	color.convert(Image.FORMAT_RGB8)
	var path=OS.get_environment("NORTH_QA_PROOF")
	if not errors and color.save_png("res://finishes/workshop_marks.png")!=OK:quit(2);return
	if path:
		color.resize(806,806,Image.INTERPOLATE_LANCZOS)
		color.save_jpg(path+"/workshop_markings.jpg",.97)
	print("RESULT ",paints.size()," checks, ",errors," failures")
	quit(1 if errors>0 else 0)
