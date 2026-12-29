extends SceneTree
# Monochrome punches. The die itself is shared, the alloy, enamel and
# ink density come from each tool. No fonts are loaded by the game.
class Plate extends Control:
	const W=512
	const H=192
	const SEALS=[
		"ИСКРА","СЕВЕР","ЛАТУНЬ   •   № 18","КЛЮЧ",
		"Т О Ч К А","58 • СТАЛЬ","С О К О Л","04   /   27",
		"R2   —   19","К О М Е Т А","В О Л Н А","III  •  07",
		"Nº 32","ПРЕДЕЛ","Северная артель","ФАРА   2А",
		"ЛИНИЯ","V I  —  8","УДАР","R   17   04",
		"ИСКРА   /   03","ПОЛЮС","Т О П О Р","З А Р Я"]
	var face=SystemFont.new()
	var simple=SystemFont.new()
	const WHITE=Color.WHITE
	func word(s,y,px,font,limit=472):
		var width=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		if width>limit:
			px=floori(px*limit/width)
			width=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		draw_string(font,Vector2((W-width)*.5,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,WHITE)
	func line(points,b=5.):
		var outline=PackedVector2Array()
		for p in points:outline.append(Vector2(p[0],p[1]))
		draw_polyline(outline,WHITE,b,true)
	func _draw():
		face.font_names=["Georgia","Times New Roman"]
		face.font_weight=700
		simple.font_names=["Bahnschrift","Arial"]
		simple.font_weight=610
		for k in SEALS.size():
			draw_set_transform(Vector2((k%2)*W,(k/2)*H),.0,Vector2.ONE)
			match k:
				0:
					line([[215,89],[202,69],[232,44],[227,62],[269,20],[285,48],[307,35],[300,78],[281,91]],8.)
					line([[248,93],[237,78],[264,48],[275,79],[266,92]],7.)
					line([[43,80],[180,80]],5.)
					line([[325,80],[467,80]],5.)
					word(SEALS[k],171,85,face)
				1:
					line([[47,100],[102,84],[153,40],[176,65],[217,37],[247,64],[312,12],[369,64],[399,55],[459,99]],6.)
					line([[153,40],[138,79],[159,69],[175,76]],4.)
					line([[312,12],[295,52],[327,41],[307,75],[351,86]],5.)
					draw_circle(Vector2(240,24),11.,WHITE,true,-1.,true)
					line([[91,100],[409,100]],4.)
					word(SEALS[k],172,86,face)
				4,6,10:
					if k==4:
						for j in 3:line([[192+j*44,63],[224+j*44,16],[256+j*44,64]],6.)
					elif k==6:
						line([[63,49],[106,18],[183,29],[245,62],[264,51],[276,54],[331,17],[382,12],[437,35],[372,30],[331,43],[257,79],[174,44],[124,30],[63,49]],6.)
					else:
						for y in [24,45,66]:
							line([[128,y],[184,y-10],[218,y-7],[264,y+7],[321,y+6],[368,y-7]],6.)
					word(SEALS[k],164,104,simple)
				12,18,21,23:
					draw_arc(Vector2(256,96),75.,.0,TAU,80,WHITE,4.,true)
					draw_arc(Vector2(256,96),82.,.0,TAU,80,WHITE,2.,true)
					for f in [-1,1]:
						for j in 4:
							var dy=float(j-2)
							line([[256+f*94,99+dy*13],[256+f*(201.-17.*j),93+dy*13]],5.)
					word(SEALS[k],111,63,face,134)
				_:
					var serif=k in [2,3,13,14,22]
					if k in [2,8,9,14,15,19,22]:
						line([[42,31],[470,31]],4.)
						line([[42,161],[470,161]],3.)
					word(SEALS[k],135 if k in [3,16] else 123,116 if serif or k==16 else 88,face if serif else simple,453)
func _initialize():call_deferred("paint")
func paint():
	var view=SubViewport.new()
	view.size=Vector2i(2*Plate.W,Plate.H*(Plate.SEALS.size()/2))
	view.transparent_bg=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var plate=Plate.new()
	plate.size=view.size
	view.add_child(plate)
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	var alpha=view.get_texture().get_image()
	var count=0
	for i in Plate.SEALS.size():
		var region=alpha.get_region(Rect2i((i%2)*Plate.W,(i/2)*Plate.H,Plate.W,Plate.H))
		var b=region.get_used_rect()
		if b.size.x>196 and b.size.y>34 and b.position.x>=8 and b.end.x<508 and b.position.y>=4 and b.end.y<189:
			count+=1
			print("PASS  stamp ",i)
		else:print("FAIL  stamp ",i," ",b)
	var out=Image.create_empty(alpha.get_width(),alpha.get_height(),false,Image.FORMAT_L8)
	for y in out.get_height():
		for x in out.get_width():
			var a=alpha.get_pixel(x,y).a
			out.set_pixel(x,y,Color(a,a,a))
	view.free()
	if out.save_png("res://finishes/hallmarks.png")!=OK:quit(2);return
	print("RESULT ",count," checks, ",Plate.SEALS.size()-count," failures")
	quit(0 if count==Plate.SEALS.size() else 1)
