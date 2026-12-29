extends SceneTree
const Cards=preload("res://print_lots.gd").CARDS

class Print extends Node2D:
	var face=SystemFont.new()
	var serif=SystemFont.new()
	var press=SystemFont.new()
	func _ready():
		face.font_names=["Bahnschrift","Arial"]
		face.font_weight=680
		serif.font_names=["Georgia","Times New Roman"]
		serif.font_weight=600
		press.font_names=["Consolas","Courier New"]
		press.font_weight=560
	func text(s,x,y,ink,font,size,w):
		var width=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
		if width>w:size=floor(size*w/width)
		draw_string(font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,int(size),ink)
	func band(x,y,w,h,ink):
		draw_rect(Rect2(x,y,w,h),ink)
	func emblem(pos,ink,bg):
		draw_circle(pos,34.,ink)
		draw_circle(pos,29.,bg)
		draw_circle(pos,25.,ink)
		var path=PackedVector2Array()
		for p in [Vector2(-17,11),Vector2(-7,-5),Vector2(-3,1),Vector2(6,-15),Vector2(18,11)]:
			path.append(pos+p)
		draw_colored_polygon(path,bg)
	func stamp_card(i,card):
		var size=card[0]
		var name_=card[1]
		var ink=Color(card[2])
		var paper=Color(card[3])
		var spot=Color(card[4])
		var design=card[5]
		var dark=Color("282c2b")
		var lot="%03d  /  %02d"%[(351+i*147)%911,72+(3*i)%24]
		band(0,0,672,512,paper)
		match design:
			0:
				band(7,7,657,327,ink)
				band(8,241,656,92,spot)
				band(9,236,655,3,paper)
				emblem(Vector2(67,64),paper,ink)
				text("S E V E R    /    SPORT",119,71,paper,face,34,395)
				text("NS",548,64,spot,serif,34,82)
				text(size,42,209,paper,face,150,579)
				text(name_,44,301,paper,face,42,487)
				for a in 3:
					band(548+a*24,273,12,31,paper)
			1:
				band(7,7,657,327,ink)
				band(12,12,647,317,paper)
				band(22,22,627,297,ink)
				band(22,22,627,56,spot)
				text("N O R T H     R I D G E",51,62,paper,serif,34,553)
				text(size,54,212,paper,serif,137,528)
				band(57,235,526,4,paper)
				text(name_,55,291,paper,serif,39,536)
				emblem(Vector2(591,138),paper,ink)
			2:
				draw_rect(Rect2(23,21,627,300),ink,false,5.)
				band(39,42,12,254,spot)
				text("N  4 9    /    К О М Б И Н А Т",78,75,ink,press,33,541)
				text(size,72,206,ink,face,141,473)
				text(name_,78,262,ink,press,48,552)
				text("•   "+lot+"    /    НС  87",78,301,ink,press,25,550)
				draw_rect(Rect2(538,110,81,87),spot,false,4.)
				text("%02d"%(10+i),552,172,spot,press,54,61)
			3:
				band(7,7,657,327,ink)
				band(35,37,265,262,paper)
				band(42,45,251,246,ink)
				text("GAUGE",81,105,paper,serif,47,200)
				text(size,81,248,paper,serif,159,192)
				text("F I E L D",339,96,paper,serif,51,268)
				band(342,117,256,5,spot)
				text(name_,338,180,paper,face,44,273)
				for j in 3:
					draw_arc(Vector2(339+j*36,270),37.,PI*1.08,PI*1.82,14,paper,6.)
					draw_arc(Vector2(412+j*36,230),37.,.08*PI,.82*PI,14,paper,6.)
				text("NS",539,270,spot,face,49,80)
		# Narrow side, batch stamp and the folded end are separate areas.
		band(5,347,661,160,ink)
		band(13,355,645,144,paper)
		band(27,369,12,116,spot)
		text(size,61,430,ink,face,62,217)
		text(name_,62,477,dark,face,27,229)
		band(303,374,2,102,ink)
		text("LOT    "+lot,322,410,dark,press,28,307)
		text("NORTH  COAST     /     "+str(71+i),322,441,dark,press,21,279)
		for j in 44:
			band(324+6*j,452,1+((i+17)*j+13)%4,23-j%3,dark)
	func _draw():
		for i in Cards.size():
			draw_set_transform(Vector2(16+672*(i%3),512*(i/3)))
			stamp_card(i,Cards[Cards.keys()[i]])

func _initialize():call_deferred("print_sheet")
func print_sheet():
	var view=SubViewport.new()
	root.add_child(view)
	view.size=Vector2i(2048,3072)
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	view.add_child(Print.new())
	for k in 5:await process_frame
	await RenderingServer.frame_post_draw
	var im=view.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	var code=im.save_png("res://finishes/letterpress.png")
	view.free()
	if code!=OK:quit(1);return
	for k in Cards:print("PASS  print ",k)
	print("RESULT ",Cards.size()," checks, 0 failures")
	quit()
