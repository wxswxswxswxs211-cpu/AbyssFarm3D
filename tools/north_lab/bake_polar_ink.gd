extends SceneTree
# Original print masters. Each 512 square cell has its own bleed. Nudge
# the plates, not the texture sampler, to leave a safe margin on a curved jar.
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
	func mountain(x,y,s,c):
		for i in 3:
			var k=32*s
			var dx=x+(i-1)*44.*s
			var r=k*(1.38 if i==1 else 1.)
			patch([dx-r,y,dx,y-r*1.22,dx+r,y,dx+r*.48,y,dx,y-r*.635,dx-r*.48,y],c)
	func drop(x,y,s,c):
		disk(x,y,s,c)
		patch([x-s*.86,y-s*.5,x,y-s*2.,x+s*.86,y-s*.5],c)
	func plus(x,y,k,c):
		rect(x-k*.5,y-k*.17,k,k*.34,c)
		rect(x-k*.17,y-k*.5,k*.34,k,c)
	func dial():
		rect(0,0,512,512,BLACK)
		disk(256,256,245,"212b2b")
		for r in [229.,183.,158.,76.]:ring(256,256,r,1.7,"989278")
		for k in 120:
			var dir=Vector2.UP.rotated(k*TAU/120.)
			var a=Vector2(256,256)+dir*226.
			var b=a-dir*(27. if k%10==0 else 18. if k%5==0 else 10.)
			rule(a.x,a.y,b.x,b.y,3.2 if k%5==0 else 1.5,CREAM)
			if k%10!=0:continue
			var p=Vector2(256.,256.)+dir*171.
			txt(str(k*3),p.x,p.y+8,20,LIGHT,42.,true)
		for k in 8:
			var d=Vector2.UP.rotated(k*TAU/8.)
			var s=d.orthogonal()*14.
			var m=Vector2(256.,256.)
			var v=m+d*(113. if k%2==0 else 90.)
			patch([v.x,v.y,m.x,m.y,m.x+s.x,m.y+s.y],SEAL)
			patch([v.x,v.y,m.x,m.y,m.x-s.x,m.y-s.y],GREY)
		for k in 4:
			var p=Vector2(256.,256.)+Vector2.UP.rotated(k*PI*.5)*133.
			txt(["N","E","S","W"][k],p.x,p.y+16,43,"e66048" if k==0 else LIGHT,54,true)
		txt("S  8",256,342,19,LIGHT,70,true)
	func pack():
		rect(0,0,512,512,"d4c9ab")
		rect(23,23,466,466,NAVY)
		rect(28,28,456,456,"d6cfb5")
		rect(28,28,456,91,RED)
		mountain(103,91,.72,CREAM)
		txt("ЛАДОГА   /   81",314,88,41,CREAM,269,true)
		txt("ТЕПЛО",248,224,114,NAVY,412,true)
		txt("КАРМАННАЯ  ГРЕЛКА",256,259,28,NAVY,355,true)
		disk(116,365,72,RED)
		for j in 3:
			var pts=PackedVector2Array()
			for k in 20:pts.append(Vector2(93.+j*23.-6.*sin(float(k)*.39),325.+k*4.3))
			draw_polyline(pts,Color(LIGHT),7.5,true)
		txt("ТЕРМОПАКЕТ",332,346,41,NAVY,245,true)
		txt("ОДНОРАЗОВЫЙ",332,384,23,NAVY,249)
		barcode(219,407,226,42,NAVY)
		for i in 4:rect(47+i*102,461,92,5,RED)
	func medical(ink,name_,sub,ref,kind):
		rect(0,0,512,512,CREAM)
		rect(0,0,512,87,ink)
		plus(64,46,48,LIGHT)
		txt("ПРИБОЙ       МЕД • 07",290,58,31,LIGHT,346,true)
		rect(0,96,512,4,ink)
		txt(name_,256,225,104,ink,451,true)
		txt(sub,256,268,31,ink,435)
		for j in 4:rule(25,288+j*6,483,288+j*6,1.6,ink)
		if kind==0:
			for j in 3:drop(58+j*46,389-j%2*26,18,ink)
		elif kind==1:
			for j in 3:
				ring(69+j*39,380,32,5,ink)
				rule(69+j*39,354,69+j*39,405,4,ink)
		else:
			ring(101,380,52,6,ink)
			plus(101,380,61,ink)
		txt(ref,332,368,44,ink,253,true)
		barcode(222,389,224,38,ink)
		rect(0,454,512,60,ink)
		txt("Ф - 24    •    СЕРИЯ   4081",256,493,24,LIGHT,428)
	func bottle():
		rect(0,0,512,512,"284543")
		mountain(258,135,1.55,"cad6ce")
		txt("КАРЕЛИЯ",256,237,85,CREAM,427,true)
		txt("ОЧИСТКА  ВОДЫ",256,280,29,"cad6ce",393)
		for j in 4:
			var a=PackedVector2Array()
			for i in 98:a.append(Vector2(72.+3.8*i,323.+j*13.+7.3*sin(.102*i)))
			draw_polyline(a,Color("92b2b0"),4.,true)
		txt("ФИЛЬТР      0,75 л",256,451,48,LIGHT,396,true)
	func satchel():
		rect(0,0,512,512,"98906b")
		for p in [[199,188,114],[188,180,108],[170,167,98]]:ring(256,223,p[2],3,"3d4337")
		mountain(256,241,1.14,"3d4337")
		txt("ПОХОД",256,297,43,"3d4337",153,true)
		txt("1,0    /    ВОДА",256,412,54,"3d4337",385,true)
		txt("N°   3104     •     76",256,464,25,"3d4337")
	func back():
		rect(0,0,512,512,CREAM)
		txt("СКЛАД  ·  СЕВЕР",256,85,44,NAVY,416,true)
		for i in 14:
			var w=318+((i*73)%98)
			rect(48,121+i*14,w,6,"757265")
		barcode(73,376,366,57,NAVY)
		txt("7  22014   03188   2",256,463,22,NAVY,261)
	func _draw():
		for j in 12:
			cell=j
			reset()
			match j:
				0:dial()
				1:pack()
				2:medical(BLUE,"РОСА","ОЧИСТКА  ВОДЫ","6 ТАБ.",0)
				3:bottle()
				4:medical("995e29","ВИТА","КОМПЛЕКС  •  12","V — 09",2)
				5:medical("9c4329","ИМПУЛЬС","ЭКСТРЕННАЯ  СЕРИЯ","A — 01",2)
				6:medical("32353b","УГОЛЬ","АКТИВИРОВАННЫЙ","4 ТАБ.",1)
				7:medical("653931","ЙОД","ДЛЯ  ОБРАБОТКИ","Р — 06",2)
				8:satchel()
				9:medical(JADE,"ТЕРМА","ТЕРМОМЕТР","Т — 23",2)
				10:back()
				11:
					rect(0,0,512,512,"595c46")
					mountain(254,266,1.52,"c0b88e")
					txt("С Е В Е Р",256,342,49,"c0b88e",345,true)

func _initialize():call_deferred("draw_page")
func draw_page():
	if DisplayServer.get_name()=="headless":quit(2);return
	var path=OS.get_environment("NORTH_QA_PROOF")
	if not path.is_absolute_path():quit(2);return
	var board=SubViewport.new()
	board.size=Vector2i(2048,1536)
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
	var ok=image.save_png(path.path_join("polar_ink.png"))
	board.free()
	quit(ok)
