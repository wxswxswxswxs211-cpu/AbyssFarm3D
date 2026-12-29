extends SceneTree
# North shore print shop. Render once in a private copy, into ../proof.
# The game only loads these local RGB prints with mipmaps.
class Press extends Node2D:
	const Face=preload("res://pixel.gd")
	const PAPER="e6d8b4"
	const SEA="386563"
	const REEF="79a099"
	const DEEP="173642"
	const RUST="b74c32"
	const SUN="e5a444"
	const HAZE="b1c8b6"
	var kind=0

	func slab(x,y,w,h,ink):
		draw_rect(Rect2(x,y,w,h),Color(ink))
	func edge(x,y,right,down,ink,weight=2.):
		draw_line(Vector2(x,y),Vector2(right,down),Color(ink),weight,false)
	func poly(points,ink):
		var shape=PackedVector2Array()
		for i in range(0,points.size(),2):shape.append(Vector2(points[i],points[i+1]))
		draw_colored_polygon(shape,Color(ink))
	func word(x,y,caption,size,ink):
		draw_string(Face.face(),Vector2(x,y),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(ink))
	func middle(x,y,caption,size,ink):
		var width=Face.face().get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
		word(roundf(x-width*.5),y,caption,size,ink)
	func circle(x,y,r,ink):
		draw_circle(Vector2(x,y),r,Color(ink))
	func gull(x,y,w,ink):
		poly([x-w,y-w*.28,x-w*.51,y-w*.33,x,y,x+w*.43,y-w*.36,x+w,y-w*.44,x+w*.42,y-w*.24,x,y+w*.19,x-w*.49,y-w*.18],ink)

	func lighthouse():
		slab(0,0,384,512,PAPER)
		slab(15,15,354,403,HAZE)
		circle(239,159,91,"ca5536")
		poly([15,248,86,222,131,231,164,209,191,206,276,236,317,219,369,211,369,277,15,277],REEF)
		poly([15,268,131,236,148,247,195,231,279,261,369,242,369,285,15,285],SEA)
		slab(15,276,354,142,"55857d")
		slab(15,278,354,2,PAPER)
		for i in 24:
			var w=103-i*2.+23*sin(i*3.18)
			slab(239-w*.5+13*sin(i*.72),281+i*5,w,1+i%3,"d69a55" if i%3!=1 else PAPER)
		# Headland, lantern, two-tone tapered masonry.
		poly([15,288,60,274,114,276,164,264,198,283,206,298,298,318,219,354,98,360,15,392],DEEP)
		poly([15,289,63,278,135,275,194,287,161,292,125,287,15,315],RUST)
		poly([97,279,112,115,151,115,167,279],PAPER)
		poly([97,279,112,115,128,115,118,279],SEA)
		poly([104,202,108,156,155,156,160,202],RUST)
		poly([104,202,108,156,126,156,122,202],"78352c")
		for y in [137,181,225]:slab(134,y,6,11,DEEP)
		slab(132,253,13,26,DEEP)
		slab(99,110,65,9,DEEP)
		slab(110,79,43,32,DEEP)
		for i in 3:slab(115+12*i,85,9,19,SUN if i<2 else PAPER)
		poly([99,80,132,57,164,80],DEEP)
		edge(132,42,132,58,DEEP,3)
		for i in 6:edge(100+12*i,96,100+12*i,111,DEEP,2)
		edge(99,96,164,96,DEEP,2)
		gull(294,65,28,DEEP);gull(318,85,17,DEEP);gull(276,93,12,DEEP)
		for i in 15:
			var y=326+i*6
			var x=78+183*absf(cos(.35*i))
			poly([15,y,x,y-4,354,y-2,x-18,y+1,15,y+2],HAZE if i%4==0 else SEA)
		poly([15,417,15,369,92,357,114,369,254,387,287,418],DEEP)
		middle(192,466,"СЕВЕРНЫЙ БЕРЕГ",36,DEEP)
		middle(192,494,"МАЯК     /     1 9 7 8",18,RUST)

	func fishing():
		slab(0,0,384,512,PAPER)
		slab(14,14,356,484,DEEP)
		circle(191,190,149,"d78d48")
		poly([15,193,71,208,153,219,186,221,258,199,322,201,370,189,370,298,15,298],RUST)
		slab(14,246,356,252,SEA)
		for i in 18:
			var yy=249+i*8
			slab(25+posmod(i*91,187),yy,79+37*cos(i),3,REEF if i%3 else "dfae64")
		poly([62,243,303,236,333,226,295,281,111,281],DEEP)
		poly([89,261,312,258,295,281,111,281],RUST)
		slab(122,193,103,47,PAPER)
		slab(131,204,85,19,SEA)
		for x in [136,163,190]:slab(x,202,6,26,PAPER)
		slab(113,186,123,9,DEEP)
		slab(157,145,41,41,DEEP)
		slab(157,152,41,12,RUST)
		edge(242,97,242,239,DEEP,6)
		edge(250,141,125,181,DEEP,3)
		edge(242,100,310,231,DEEP)
		edge(207,124,277,124,DEEP,4)
		poly([244,98,244,74,283,81],PAPER)
		for i in 26:
			var x=21+posmod(93*i,257)
			var y=283+i*3
			slab(x,y,28+posmod(71*i,64),1+i%3,PAPER if i%3==1 else DEEP)
		gull(107,135,31,DEEP);gull(185,86,21,PAPER)
		slab(14,368,356,130,DEEP)
		middle(192,420,"ПРИЧАЛ  04",48,PAPER)
		middle(192,457,"РЫБНЫЙ  ПОРТ",24,SUN)
		slab(49,475,286,2,SEA)

	func timetable():
		slab(0,0,384,512,"cfbea1")
		slab(12,12,360,488,"efe3c4")
		slab(12,12,360,88,SEA)
		slab(12,94,360,6,DEEP)
		middle(192,52,"АВТОБУС   № 12",30,PAPER)
		middle(192,80,"ВОКЗАЛ    –    ПОРТ",18,HAZE)
		var stops=["ВОКЗАЛ","ШКОЛА","РЫНОК","БОЛЬНИЦА","ДЕПО","ПРИЧАЛ","ПОРТ"]
		edge(38,137,38,342,SEA,5)
		for i in 7:
			var y=137+i*34
			circle(38,y,10 if i%3==0 else 7,SEA)
			circle(38,y,4,PAPER)
			word(62,y+7,stops[i],18,DEEP)
			word(208,y+7,"%02d:%02d"%( [6,(i*7+3)] ),18,SEA)
			word(294,y+7,"17:%02d"%[i*7+6],18,RUST)
			slab(60,y+14,289,1,"b3b599")
		middle(192,403,"ВЫХОДНЫЕ",24,RUST)
		middle(192,438,"08:10    •    13:20    •    16:30",18,DEEP)
		edge(30,470,354,470,RUST,2)
		edge(241,479,332,441,RUST,4)
		edge(282,469,311,479,RUST,3)

	func chalk():
		slab(0,0,384,192,"263331")
		var items=["БОРЩ","УХА","ХЛЕБ","СУП ДНЯ"] if kind==3 else ["ЧАЙ","КОФЕ","МОРС","МОЛОКО"]
		middle(192,39,"О Б Е Д" if kind==3 else "Н А П И Т К И",24,"d79d69")
		edge(23,49,353,47,REEF)
		for i in 4:
			var y=76+i*32
			word(33,y,items[i],24,PAPER)
			for j in 6:slab(168+19*j,y-8,8,2,"88a194")
			word(294,y,str([32,38,6,22,9,17,12,8][(kind-3)*4+i]),24,PAPER)
		for j in 3:
			gull(54+j*21,22+j%2*8,9,HAZE)
	# Two small landscape linocuts, designed to read from across the room.
	func pine(x,y,h,col):
		slab(x-h*.014,y-h*.44,h*.028,h*.44,col)
		for i in 4:
			var top=y-h*(1.-.169*i)
			var w=h*(.104+.029*i)
			poly([x,top,x+w,top+h*.361,x+h*.017,top+h*.324,x,top+h*.372,x-w,top+h*.347],col)
	func valley():
		slab(0,0,384,256,"cbbea2")
		slab(7,7,370,242,"948b7d")
		slab(8,8,368,240,"b2bfba")
		circle(126,76,39,"efe0b7")
		poly([8,122,43,79,71,101,89,96,130,134,174,97,187,107,195,97,252,39,264,55,274,53,312,101,352,73,376,93,376,186,8,186],"697b80")
		poly([147,122,194,97,252,39,220,97,241,85,206,126,191,113,147,146],"dad6be")
		poly([250,42,264,55,274,53,308,99,279,76,275,81,266,69,261,73],"f1e6c9")
		poly([8,108,94,135,157,143,216,134,335,96,376,119,376,202,8,202],"445962")
		for i in 44:
			pine(38+i*7.7,151+28*sin(.124*i),16+7*sin(.94*i),"445962")
		slab(8,162,368,86,"91a99e")
		for i in 19:
			slab(80+54*sin(i*2.1),164+i*4,77+12*cos(i*3.2),2,"dbd7ad" if i%2 else REEF)
		poly([8,120,59,150,86,183,164,195,59,192,33,212,8,216],DEEP)
		poly([89,248,166,216,215,211,252,195,282,193,322,142,376,116,376,248],DEEP)
		for t in [[287,206,84],[333,178,139],[359,214,65],[305,202,51],[259,211,31],[39,179,109],[17,144,36]]:pine(t[0],t[1],t[2],DEEP)
		slab(190,175,44,5,RUST)
		edge(213,145,213,176,DEEP,2)
		poly([210,145,210,172,191,172],PAPER)
		poly([215,152,215,172,227,172],PAPER)
		gull(81,56,11,DEEP)
		gull(53,42,9,DEEP)

	func yard():
		slab(0,0,384,256,"955341")
		slab(8,8,368,181,"d4ab78")
		circle(283,131,68,"f0d290")
		poly([8,142,93,128,193,158,319,128,376,136,376,184,8,184],"ab6847")
		for i in 34:pine(17+i*10.4,164+sin(i*.23)*23,29+12*sin(i*7.3),"774739")
		poly([8,189,81,137,193,155,275,148,376,125,376,230,8,230],"593d39")
		slab(99,144,104,43,"794b3a")
		poly([82,152,114,123,190,128,215,154],DEEP)
		poly([178,152,196,131,216,152,216,189,178,189],"ab6847")
		slab(126,101,10,34,DEEP)
		for x in [110,145,189]:
			slab(x,160,15,18,"dfa34f")
			slab(x+7,160,2,18,"67342b")
		poly([8,177,117,187,193,183,249,173,376,167,376,248,8,248],"734738")
		poly([51,248,125,219,248,203,153,197,111,189,183,193,251,193,303,203,245,221,162,248],"cc8056")
		for pair in [[23,43],[61,26],[324,21],[351,63]]:
			var x=pair[0];var y=pair[1]
			edge(x-12,246,x+4,y,DEEP,9)
			edge(x,117,x-9,76,DEEP,5)
			edge(x-10,83,x-25 if x>40 else 9,66,DEEP,3)
			edge(x-2,154,x+23,86,DEEP,4)
			edge(x+19,98,x+13,67,DEEP,3)
			for i in 19:
				circle(clampf(x+17.*sin(i*1.94),16.,368.),y+10+16.*cos(i*2.14),7.+4.*sin(i),"a84629" if i%3 else "ca6e36")
		gull(201,61,15,DEEP);gull(246,84,13,DEEP);gull(227,49,12,DEEP)
	func _draw():
		match kind:
			0:lighthouse()
			1:fishing()
			2:timetable()
			5:valley()
			6:yard()
			_:chalk()

func _initialize():call_deferred("print_plates")
func print_plates():
	if DisplayServer.get_name()=="headless" or not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path("res://../proof")):quit(2);return
	var v=SubViewport.new()
	v.disable_3d=true
	v.render_target_update_mode=SubViewport.UPDATE_DISABLED
	root.add_child(v)
	var art=Press.new()
	v.add_child(art)
	var printed=0
	var pages=["lightkeeper","trawler","timetable","lunch","coffee","inlet","birches"]
	for key in pages:
		v.size=Vector2i(384,512 if printed<3 else (192 if printed<5 else 256))
		art.kind=printed
		art.queue_redraw()
		v.render_target_update_mode=SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		var im=v.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		var out=ProjectSettings.globalize_path("res://../proof/"+key+".png")
		if im.get_pixel(14,24)==im.get_pixel(171,155) and printed<3:break
		if im.save_png(out)!=OK:break
		print("PASS  ",key)
		printed+=1
	v.queue_free();await process_frame
	print("RESULT ",printed," checks, ",pages.size()-printed," failures")
	quit(0 if printed==pages.size() else 1)
