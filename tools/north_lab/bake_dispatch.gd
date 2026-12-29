extends SceneTree
# Same type, press and inks as the pantry. The two families have
# different labels. They share type settings and the harbour seal.
const Office=preload("res://bake_supplies.gd")
class Press extends Office.Press:
	const NAVY="1d3642"
	const TEAL="165152"
	const GOLD="a37939"
	const GREY="aaada1"
	func seal(x,y,r,bg,fg):
		dot(x,y,r,bg)
		ring(x,y,r*.904,fg,r*.038)
		ring(x,y,r*.824,fg,r*.008)
		# Six arms around the staff identify the coastal rescue service.
		for k in 3:
			var a=Vector2.from_angle(k*PI/3.+PI*.5)*r*.669
			draw_line(Vector2(x,y)-a,Vector2(x,y)+a,Color(fg),r*.302,true)
		path([x,y-r*.538,x,y+r*.538],bg,r*.058)
		var loop=[]
		for i in 31:
			var u=i/30.
			loop.append(x+sin(12.*u+.81)*(r*.141-r*u*.086))
			loop.append(y-(.344-u*.731)*r)
		path(loop,bg,r*.044)
		dot(x+.116*r,y-.33*r,r*.048,bg)
	func pharmacy():
		rect(0,0,2048,560,MILK)
		rect(0,14,2048,9,GOLD)
		rect(0,36,2048,102,TEAL)
		rect(0,151,2048,4,TEAL)
		rect(0,482,2048,48,TEAL)
		rect(0,539,2048,4,GOLD)
		for side in [-1,1]:
			var x=1024+220*side
			for q in 4:rect(x-76,72+7*q,152,3,LINEN)
		seal(1024,90,72,TEAL,IVORY)
		txt("АПТЕКА",1024,201,34,TEAL,small)
		txt("СЕВЕРИН",1024,311,109,NAVY,head,590.)
		txt("№ 07",1024,397,64,RED,head)
		rect(754,358,128,2,GOLD);rect(1166,358,128,2,GOLD)
		txt("К О Л Л Е К Ц И Я    /    20",1024,450,23,TEAL,small)
		txt("Б Е Р Е Г О В А Я    С Т А Н Ц И Я",1024,514,23,IVORY,small)
		for i in 2:
			var u=369 if i==0 else 1669
			txt(["Г О Р О Д С К А Я   А П Т Е К А","О Т Д Е Л   К О Н Т Р О Л Я"][i],u,97,24,IVORY,small)
			txt(["БЕРЕГОВОЙ РАЙОН","ПАРТИЯ  0418"][i],u,229,34,TEAL,head)
			txt(["СКЛАД  12    •    РЕЗЕРВ","СЕРИЯ  82    /    № 0007"][i],u,285,26,NAVY,condensed)
			rect(u-199,301,398,2,GOLD)
			if i==0:
				code(u-148,318,296,121,9)
			else:
				txt("ПРИМОРСКАЯ  АРТЕЛЬ",u,378,28,NAVY,small)
				txt("ПЕЧАТЬ   14  —  82",u,423,23,TEAL,condensed)
	func kit():
		draw_set_transform(Vector2(0.,560.))
		rect(0,0,1024,768,"ddd7b7")
		rect(12,12,1000,744,NAVY);rect(26,26,972,716,MILK)
		rect(42,42,940,684,GOLD);rect(47,47,930,674,MILK)
		for x in [87,937]:
			for y in [89,679]:
				dot(x,y,12,GOLD);dot(x,y,8,NAVY)
		seal(512,273,182,RED,MILK)
		txt("М Е Д И Ц И Н С К А Я",512,511,38,NAVY,small)
		txt("АПТЕЧКА",512,607,99,NAVY,head)
		txt("БЕРЕГОВАЯ СЛУЖБА     /     № 12",512,672,28,RED,small)
		for x in [108,732]:
			for n in 3:rect(x,253+17*n,184,5,GOLD)
		draw_set_transform(Vector2(1024.,560.))
		rect(0,0,1024,384,"cbc3a2")
		rect(7,7,1010,370,TEAL);rect(19,19,986,346,MILK)
		for y in [41,319]:rect(19,y,986,24,TEAL)
		seal(178,192,102,TEAL,MILK)
		txt("БИНТ",556,208,123,NAVY,head,418.)
		txt("М А Р Л Е В Ы Й",556,273,37,TEAL,small)
		txt("03",870,200,85,RED,condensed)
		txt("РУЛОНА",869,258,28,NAVY,small)
		draw_set_transform(Vector2(1024.,944.))
		rect(0,0,1024,384,NAVY)
		rect(14,14,996,356,LINEN);rect(20,20,984,344,NAVY)
		txt("БЕРЕГОВАЯ  СЛУЖБА",512,101,58,IVORY,head)
		txt("РЕЗЕРВ  /  СКЛАД   12",512,176,42,LINEN,small)
		rect(69,200,886,3,LINEN)
		txt("БС  •  8374 — 12",512,304,80,IVORY,condensed)
	func sizes():
		for j in 4:
			draw_set_transform(Vector2(512.*j,1328.))
			var dyed=["662f28","243d3a","2d4754","423728"][j]
			rect(0,0,512,352,dyed)
			rect(12,12,488,328,LINEN);rect(18,18,476,316,dyed)
			mountain(47,188,418,132,BRASS,MILK)
			dot(224,103,28,LINEN)
			spruce(88,196,1.123,dyed);spruce(147,198,.783,dyed)
			txt("БЕРЕГ",256,268,86,IVORY,head)
			txt("С Е Р И Я    0"+str(j+1),256,310,21,LINEN,small)
			draw_set_transform(Vector2(512.*j,1680.))
			rect(0,0,512,368,MILK)
			rect(14,14,484,340,dyed);rect(24,24,464,320,MILK)
			txt(["ХЛОПОК","СУКНО","ЛЁН","САРЖА"][j],256,103,54,dyed,head)
			txt(["M  /  48","L  /  52","M  /  48","32  /  46"][j],256,210,82,dyed,small)
			rect(78,243,356,3,dyed)
			txt("БЕРЕГ   •   № 0"+str(j+1),256,305,36,dyed,small)
	func _draw():
		head.font_names=["Georgia","Times New Roman"]
		head.font_weight=700
		book.font_names=["Georgia","Times New Roman"]
		small.font_names=["Bahnschrift","Arial"]
		small.font_weight=630
		condensed.font_names=["Consolas","Courier New"]
		condensed.font_weight=700
		italic.font_names=["Georgia","Times New Roman"]
		italic.font_italic=true
		pharmacy()
		kit()
		sizes()

func _initialize():call_deferred("run")
func run():
	if DisplayServer.get_name()=="headless":quit(2);return
	var view=SubViewport.new()
	view.size=Vector2i(2048,2048)
	view.transparent_bg=true
	view.msaa_2d=Viewport.MSAA_4X
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var sheet=Press.new()
	sheet.size=view.size
	view.add_child(sheet)
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	var color=view.get_texture().get_image()
	var errors=0
	var paints=[Rect2i(0,0,2048,560),Rect2i(0,560,1024,768),Rect2i(1024,560,1024,384),Rect2i(1024,944,1024,384),Rect2i(0,1328,2048,720)]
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
	if not errors and color.save_png("res://finishes/dispatch.png")!=OK:quit(2);return
	if path:
		color.resize(806,806,Image.INTERPOLATE_LANCZOS)
		color.save_jpg(path+"/print73.jpg",.97)
	print("RESULT ",paints.size()," checks, ",errors," failures")
	quit(1 if errors>0 else 0)
