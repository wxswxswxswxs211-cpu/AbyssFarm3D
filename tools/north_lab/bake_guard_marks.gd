extends SceneTree
# Woven tabs, serials, vehicle club patches and unit stencils.
# All lettering is drawn by the material press from the bundled OFL font.
class Press extends Control:
	const NAVY="233440"
	const RED="a33f36"
	const BLUE="305676"
	const BLACK="202526"
	const CREAM="eae3cd"
	const LIGHT="f4efdd"
	const GREY="58655d"
	const SEAL="94896b"
	const JADE="276460"
	var font=FontFile.new()
	var heavy=FontVariation.new()
	var linen=FontVariation.new()
	func _ready():
		assert(font.load_dynamic_font("res://art/RobotoCondensed-Variable.ttf")==OK)
		heavy.base_font=font
		heavy.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("weight"):815}
		linen.base_font=font
		linen.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("weight"):470}
	func txt(word,x,y,h,ink=BLACK,w=430.,bold=false):
		var f=heavy if bold else linen
		var width=f.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,h).x
		var scale_x=minf(1.,w/maxf(1.,width))
		draw_set_transform_matrix(get_transform_for_cell()*Transform2D(0.,Vector2(x,y)).scaled_local(Vector2(scale_x,1.)))
		draw_string(f,Vector2(-width*.5,0.),word,HORIZONTAL_ALIGNMENT_LEFT,-1,h,Color(ink))
		reset()
	var cell=0
	func get_transform_for_cell():
		return Transform2D(0.,Vector2(cell%4,cell/4)*512.)
	func reset():draw_set_transform_matrix(get_transform_for_cell())
	func rect(x,y,w,h,c):draw_rect(Rect2(x,y,w,h),Color(c))
	func rule(x,y,a,b,w,c):draw_line(Vector2(x,y),Vector2(a,b),Color(c),w,true)
	func ring(x,y,r,w,c):draw_arc(Vector2(x,y),r,0.,TAU,140,Color(c),w,true)
	func disk(x,y,r,c):draw_circle(Vector2(x,y),r,Color(c),true,-1.,true)
	func patch(points,c):
		var p=PackedVector2Array()
		for i in range(0,points.size(),2):p.append(Vector2(points[i],points[i+1]))
		draw_colored_polygon(p,Color(c))
	func barcode(x,y,w,h,c):
		var j=0.
		var i=0
		while j<w-5.:
			var n=1.+float(((i*7)^((i+1)*53))%7)*.71
			rect(x+j,y,n,h-6. if i%8>0 else h,c)
			j+=n+2.3+(i%4)*.4
			i+=1
	func border(x,y,w,h,c,width):
		draw_rect(Rect2(x,y,w,h),Color(c),false,width,true)
	func pole(x,y,h,c):
		var q=h*.01
		patch([x-42*q,y+34*q,x-8*q,y-21*q,x-8*q,y-47*q,x,y-57*q,x+8*q,y-47*q,x+8*q,y-21*q,x+42*q,y+34*q,x,y+11*q],c)
		patch([x-37*q,y+47*q,x,y+23*q,x+37*q,y+47*q,x,y+38*q],c)
	func woven(bg,light,word,width=434):
		rect(0,0,512,512,bg)
		border(14,19,484,474,light,5)
		txt(word,256,390,368,light,width,true)
	func brand(bg,light,word,series):
		rect(0,0,512,512,bg)
		for k in range(2):
			var off=12+k*9
			border(off,off,512-2*off,512-2*off,light,2.5)
		pole(256,148,180,light)
		txt(word,256,368,142,light,409,true)
		txt(series,256,456,58,light,383,true)
	func serial(code,t):
		rect(0,0,512,512,"c7c2a6")
		border(19,21,474,470,"333736",4)
		txt("МЕХАНИЧЕСКИЙ ЗАВОД   № 7",257,86,71,BLACK,438,true)
		rule(18,117,493,117,5,BLACK)
		txt(code,205,243,136,BLACK,330,true)
		txt("№  04  /  701  /  "+str(t),202,311,62,BLACK,329)
		ring(430,224,50,5,"6f5747")
		txt("ОТК",430,239,46,"6f5747",86,true)
		rule(18,339,493,339,4,BLACK)
		barcode(49,364,409,93,BLACK)
	func _draw():
		for k in 16:
			cell=k
			reset()
			var lime="d7cfaf"
			var white="edeadf"
			var slate="1e2426"
			match k:
				0:woven("151c21",white,"ПОЛИЦИЯ")
				1:woven("d8d9cc","27334b","ПРЕССА")
				2:brand("4b5140",lime,"ДОЗОР","ГРУППА   04")
				3:
					rect(0,0,512,512,"212828")
					patch([48,33,464,33,464,306,256,486,48,306],"beb8a1")
					patch([67,53,445,53,445,293,256,460,67,293],"263139")
					pole(256,217,256,"ccc5a7")
					txt("04",256,401,87,"ccc5a7",132,true)
				4:serial("БП-17",84)
				5:serial("Щ-6",16)
				6:woven("373c2e","bbbca4","0 7 • Д")
				7:woven("272e31","ece8db","1 3")
				8:
					rect(0,0,512,512,"897749")
					disk(256,256,214,"6c2626")
					ring(256,256,222,14,"edcf84")
					txt("04",256,364,301,"ebd69e",327,true)
				9:brand("272d31","e1ded0","БОР","РАЛЛИ  /  88")
				10:woven("a44431","ebdeba","ВИРАЖ")
				11:woven("36413c","ced0b4","A  •  II")
				12:brand("1f2325","e7dfcf","ЯР","ЛИНИЯ   /   5")
				13:woven("d3caae","222424","Р Е Й С")
				14:brand("544138","e5ce9d","КРАЙ","ШВЕЙНЫЙ  ЦЕХ")
				15:
					rect(0,0,512,512,slate)
					pole(256,256,392,white)

func _initialize():call_deferred("draw_page")
func draw_page():
	if DisplayServer.get_name()=="headless":quit(2);return
	var path=OS.get_environment("NORTH_QA_PROOF")
	if not path.is_absolute_path():quit(2);return
	var board=SubViewport.new()
	board.size=Vector2i(2048,2048)
	board.disable_3d=true
	board.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(board)
	var press=Press.new()
	press.size=board.size
	board.add_child(press)
	for k in 4:await process_frame
	await RenderingServer.frame_post_draw
	var image=board.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	var ok=image.save_png(path.path_join("guard_marks.png"))
	board.free()
	quit(ok)
