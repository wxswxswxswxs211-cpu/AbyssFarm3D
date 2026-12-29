extends SceneTree
# The press lays out an entire sheet in one pass. The stock, fingerprints,
# misregistration and fold shading are evaluated by the material in game.
class Press extends Control:
	const INK="1d292e"
	const MILK="ede4c4"
	const LINEN="e1cc96"
	const IVORY="fff4d5"
	const BRASS="bd9956"
	const DEEP="17383b"
	const RED="852d26"
	const CORAL="c95632"
	const PINE="174638"
	var book=SystemFont.new()
	var head=SystemFont.new()
	var small=SystemFont.new()
	var condensed=SystemFont.new()
	var italic=SystemFont.new()
	func txt(s,x,y,sz,c,font,limit=1000.,align=.5):
		var w=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
		if w>limit:
			sz=maxi(7,floori(sz*limit/w))
			w=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
		draw_string(font,Vector2(x-w*align,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,Color(c))
	func rect(x,y,w,h,c):
		draw_rect(Rect2(x,y,w,h),Color(c))
	func path(a,c,w=2.):
		var p=PackedVector2Array()
		for i in range(0,a.size(),2):p.append(Vector2(a[i],a[i+1]))
		draw_polyline(p,Color(c),w,true)
	func fill(a,c):
		var p=PackedVector2Array()
		for i in range(0,a.size(),2):p.append(Vector2(a[i],a[i+1]))
		draw_colored_polygon(p,Color(c))
	func dot(x,y,r,c):
		draw_circle(Vector2(x,y),r,Color(c),true,-1.,true)
	func ring(x,y,r,c,w=2.):
		draw_arc(Vector2(x,y),r,.0,TAU,92,Color(c),w,true)
	func twig(x,y,s,d):
		var k=s*d
		path([x,y,x+k*12.,y-28.*s,x+k*16.,y-64.*s],BRASS,2.*s)
		for i in 5:
			var a=x+k*(4.+i*2.8)
			var b=y-(i*10.+5.)*s
			for side in [-1.,1.]:
				var reach=(side*12.+3.)*k
				fill([a,b,a+reach*.2,b-9.*s,a+reach,b-14.*s,a+reach*.66,b-5.*s],BRASS)
	func code(x,y,w,h,seed_):
		rect(x,y,w,h,MILK)
		var ix=6
		for i in 128:
			var step=1+((i*i*3+seed_+i)%7)%4
			if ix+step>=w-6:break
			if i%2==0:rect(x+ix,y+4,step,h-22,INK)
			ix+=step
		txt("4  6042  8300  2"+str(seed_),x+w*.5,y+h-5,13,INK,small,w-14.)
	func pressmark(x,y,k):
		for i in 31:
			var q=Vector2.from_angle(i*TAU/31.)
			draw_line(Vector2(x,y)+q*54.,Vector2(x,y)+q*59.,Color(k),3.,true)
		ring(x,y,50.,k,2.5)
		ring(x,y,44.,k,1.)
		path([x-29,y+3,x-15,y-11,x-6,y-4,x+6,y-22,x+28,y+3],k,4.)
		path([x-22,y+8,x+24,y+8],k,2.)
		txt("СЕВЕР",x,y+24,12,k,head)
	func mountain(x,y,w,h,far,near):
		var high=[]
		for k in 45:
			var f=k/44.
			high.append(x+f*w)
			high.append(y-h*(.4+.22*cos(f*13.5)+.13*sin(f*26.+.21)+.07*cos(k*1.93)))
		fill(high+[x+w,y,x,y],far)
		var p=[]
		for k in 26:
			var f=k/25.
			p.append(x+f*w)
			p.append(y-h*(.18+.12*sin(f*14.+1.54)+.036*cos(k*1.41)))
		fill(p+[x+w,y,x,y],near)
	func spruce(x,y,s,c):
		rect(x-s*2.,y-94.*s,s*4.,94.*s,c)
		for i in 7:
			var w=(i*4.+8.)*s
			var at=y+(-92.+i*11.)*s
			fill([x,at-21.*s,x-w,at+13.*s,x-w*.45,at+10.*s,x-w*.68,at+17.*s,x,at+12.*s,x+w*.69,at+17.*s,x+w*.53,at+10.*s,x+w,at+14.*s],c)
	func bull(x,y):
		# Engraved head and uneven horns.
		for d in [-1.,1.]:
			fill([x+28*d,y-27,x+57*d,y-39,x+78*d,y-54,x+74*d,y-28,x+61*d,y-17,x+38*d,y-8,x+31*d,y+9,x+19*d,y+25,x+18*d,y+41,x,y+45,x,y-29],RED)
			fill([x+37*d,y-17,x+55*d,y-19,x+63*d,y-11,x+51*d,y-4,x+37*d,y-6],RED)
			fill([x+43*d,y-28,x+66*d,y-39,x+73*d,y-44,x+64*d,y-30],LINEN)
			path([x+13*d,y-5,x+23*d,y-8,x+33*d,y-8],IVORY,3.)
			dot(x+21*d,y-3,2.,IVORY)
			for j in 5:path([x+(9+j*4)*d,y-23,x+(6+j*4)*d,y-12],BRASS,1.6)
		fill([x-7,y-26,x+5,y-24,x+2,y+4,x+7,y+13,x-4,y+25,x-1,y+2],LINEN)
		fill([x-18,y+20,x+15,y+21,x+20,y+32,x+8,y+39,x-13,y+38,x-20,y+32],MILK)
		dot(x-10,y+28,3.,RED)
		dot(x+10,y+28,3.,RED)
	func pod(x,y):
		fill([x-81,y+32,x-49,y-12,x-18,y-36,x+62,y-33,x+86,y-47,x+72,y-21,x+25,y+24,x-34,y+38],PINE)
		fill([x-71,y+27,x-47,y-4,x+3,y-31,x+60,y-28,x+19,y+12,x-39,y+30],"87a84f")
		for j in 5:
			var a=x-46.+j*23.
			var b=y-3.-sin((j-1.)*.62)*17.
			dot(a,b,14.,PINE)
			dot(a,b-1.,12.,"b1c953")
			dot(a-4.,b-5.,4.,IVORY)
		path([x-73,y+32,x-34,y+29,x+17,y+16,x+66,y-18],LINEN,3.)
		path([x-62,y-2,x-79,y-8,x-76,y-23,x-66,y-21,x-65,y-16,x-88,y-21],PINE,3.)
	func sprat(x,y):
		for i in [-1,1]:
			var h=y+i*21
			var a=x+9*i
			fill([a-93,h+21,a-87,h+3,a-95,h-14,a-53,h-6,a-2,h-20,a+10,h-29,a+22,h-21,a+52,h-19,a+84,h-4,a+92,h+4,a+42,h+17,a-1,h+16,a-44,h+5,a-61,h+2],"18314a")
			fill([a-49,h,a+5,h-10,a+57,h-10,a+77,h+4,a+43,h+11,a-10,h+6],"8bb7ba")
			path([a-49,h+1,a+26,h-2,a+43,h+7],IVORY,3.)
			for j in 9:path([a-28+j*8,h-6,a-31+j*8,h-1],INK,2.)
			dot(a+63,h-3,6.,IVORY)
			dot(a+64,h-3,3.,INK)
	func tin(k):
		draw_set_transform(Vector2(.0,384.*k))
		var a=[RED,"365638","244059"][k]
		var b=["c67a49","9fa355","c49141"][k]
		var c=["572420","203628","162939"][k]
		var name=["ГОВЯДИНА","ГОРОШЕК","КИЛЬКА"][k]
		rect(0,0,2048,384,a)
		for hi in [0,1]:
			var pos=hi*356
			rect(0,pos,2048,28,c)
			rect(0,pos+7,2048,12,b)
			rect(0,pos+12,2048,2,MILK)
		rect(0,62,2048,258,MILK)
		for sy in [69,312]:
			rect(0,sy,2048,3,b)
			for j in 70:fill([j*31,sy+1,j*31+6,sy-3,j*31+13,sy+1,j*31+6,sy+5],b)
		# Front, framed by wheat and a field of five rays.
		for i in 2:
			var d=1 if i==1 else -1
			var x=1024+237*d
			fill([x-46*d,145,x+50*d,115,x+37*d,155,x+64*d,179,x-32*d,171],b)
			fill([x-24*d,145,x+42*d,130,x+29*d,157,x+53*d,170,x-21*d,163],a)
			twig(1024+258*d,268.,1.4,d)
			twig(1024+273*d,258.,1.21,d)
			twig(1024+161*d,132.,1.,d)
			txt("№ "+str(14+k*7) if i==0 else "325 г",x,109,29,c,small,124)
		dot(1024,103,86,a)
		dot(1024,103,81,b)
		dot(1024,103,76,IVORY)
		ring(1024,103,69,LINEN,3.)
		if k==0:bull(1024,110)
		if k==1:pod(1024,104)
		if k==2:sprat(1024,104)
		txt(name,1024,255,91,b,head,491)
		txt(name,1024,252,91,c,head,491)
		txt(["Т У Ш Ё Н А Я","З Е Л Ё Н Ы Й","В   Т О М А Т Е"][k],1024,290,31,a,small,374)
		txt("П Р И М О Р С К А Я    А Р Т Е Л Ь",1024,347,21,MILK,small,556)
		# Rear panels. Gutter over the bonded sheet edge.
		for x in [44,552,1431,1966]:
			rect(x,84,2,210,b)
		for x in [1452]:
			txt(["Мясные консервы","Овощные консервы","Рыбные консервы"][k],x,122,27,c,head,385,.0)
			rect(x,136,352,3,a)
			for j in 4:
				var line=["Продукт готов к употреблению","Беречь от прямого света","Дата выпуска на крышке","Сделано в Приморье"][j]
				txt(line,x,166+j*29,20,c,book,350,.0)
			rect(x,277,352,2,b)
		pressmark(654,194,a)
		pressmark(1356,194,a)
		code(1815,162,126,88,17+k)
		txt("№ 07 / 1"+str(k),1873,136,18,a,small)
		txt("Пищевая ценность на 100 г",305,124,25,c,small)
		var data=[
			["Белки",["16,8","3,6","14,5"][k]+" г"],
			["Жиры",["17,0","0,2","8,0"][k]+" г"],
			["Углеводы",["0,0","9,8","4,2"][k]+" г"]]
		for j in 4:
			rect(91,142+j*36,442,2,a)
			if j==3:break
			txt(data[j][0],123,170+j*36,22,c,book,262,.0)
			txt(data[j][1],506,170+j*36,22,c,book,120,1.)
		rect(344,142,2,108,a)
		txt("Масса нетто     •     325 г",306,282,20,a,small)
		for x in [823,1225]:
			txt("✦  ✦  ✦",x,289,18,b,book)
		rect(2015,17,9,350,c)
		rect(2025,23,3,330,b)
	func drink(k):
		draw_set_transform(Vector2(k*1024,1152))
		var ink=PINE if k else "952e21"
		var low="102f2e" if k else "582130"
		var top="8ab69a" if k else "e88e3c"
		var sun="c4ce7e" if k else "f6c54b"
		var name="ПИХТА" if k else "СЕВЕР"
		rect(0,0,1024,512,ink)
		rect(0,0,1024,137,low)
		rect(0,159,1024,3,sun)
		for i in 2:
			var x=256+i*512
			dot(x,179,134,low)
			dot(x,179,128,sun)
			dot(x,179,122,top)
			for j in 9:
				var w=sin(.27*(j+1))*77.
				rect(x-w,94+j*16,w*2,3,sun)
			dot(x-31,149,46,sun)
			if k:
				mountain(x-107,221,214,112,MILK,DEEP)
				spruce(x+31,235,1.46,PINE)
				spruce(x-8,231,1.07,low)
				spruce(x+66,231,.76,low)
				spruce(x-38,228,.46,PINE)
			else:
				fill([x+3,120,x-85,114,x+3,125],MILK)
				fill([x+16,119,x+84,103,x+16,124],MILK)
				fill([x-19,203,x+1,129,x+22,129,x+36,203],IVORY)
				fill([x-11,174,x+32,168,x+28,146,x-6,151],ink)
				fill([x+17,129,x+22,129,x+36,203,x+27,203],LINEN)
				rect(x-3,112,30,20,low)
				rect(x+2,116,19,10,IVORY)
				fill([x-8,112,x+12,99,x+32,112],low)
				fill([x-114,221,x-71,201,x-22,198,x+13,182,x+74,206,x+95,206,x+121,219,x+101,237,x-95,237],low)
				for j in 3:path([x-68,151-j*11,x-62,155-j*11,x-54,151-j*11],low)
			for j in 3:
				var y_0=222+j*14
				var width=106-14*j
				fill([x-width,y_0,x-52,y_0+6,x-11,y_0-1,x+42,y_0+8,x+width,y_0,x+width-6,y_0+11,x+32,y_0+14,x-38,y_0+10,x-width+8,y_0+15],low if j!=1 else MILK)
			fill([x-193,327,x-157,278,x+193,255,x+153,304,x+165,364,x-163,385],low)
			path([x-156,280,x+181,257],sun,4.)
			path([x-158,382,x+157,363],sun,4.)
			txt(name,x,352,85,top,head,300)
			txt(name,x,348,85,IVORY,head,300)
			txt("Х В О Й Н Ы Й" if k else "А П Е Л Ь С И Н",x,421,24,MILK,small)
			txt("ГАЗИРОВАННЫЙ   •   330 мл",x,459,19,sun,condensed,246)
		for y in [18,483]:
			rect(0,y,1024,3,top)
			rect(0,y+8,1024,7,sun)
		code(452,199,120,82,23+k)
		txt("0,33 л",512,346,22,MILK,head)
		for j in 9:
			rect(23,206+j*14,47+j%3*12,3,top)
			rect(938,206+j*14,34+j%4*8,3,top)
	func river(bottle):
		var h=560 if bottle else 384
		var a="162f38" if bottle else "265775"
		var b="306c6a" if bottle else "6ca1b8"
		var c="b79852" if bottle else "ddcead"
		draw_set_transform(Vector2(0,1664 if bottle else 2224))
		rect(0,0,1536,h,a)
		for j in 8:
			var line=[]
			for i in 193:
				line.append(i*8.)
				line.append(h*.21+10.*sin(.24*i+.9*j)+16.*cos(.09*i+.04*j)+8.*j)
			path(line,b,2.)
		var x=768.
		var radius=186. if bottle else 140.
		var bottom=h*.654
		dot(x,h*.42,radius+11,c)
		dot(x,h*.42,radius+5,IVORY)
		dot(x,h*.42,radius,MILK)
		if bottle:
			dot(x-55,h*.343,52.,"cd7c47")
		else:
			for i in 12:
				var dir=Vector2.from_angle(TAU*i/12.+.1)
				var center=Vector2(x-62.,.343*h)
				draw_line(center+dir*17.,center+dir*27.,Color(b),3.,true)
			dot(x-62.,h*.343,14.,a)
		mountain(x-radius+5,bottom,2.*radius-10,h*.42,b,a)
		fill([x-112,bottom-61,x+12,bottom-158,x+48,bottom-112,x+83,bottom-84,x+127,bottom-76,x+111,bottom-32],a)
		fill([x-51,bottom-101,x+12,bottom-158,x+63,bottom-97,x+15,bottom-117,x+4,bottom-112,x-6,bottom-125],IVORY)
		for i in 4:
			var y=bottom-30.-i*10.
			path([x-93,y,x-38,y-2,x-26,y+1,x+3,y,x+32,y-4,x+120,y-4],MILK if i==2 else b,3.)
		if not bottle:
			for i in 3:
				var v=bottom-27.+i*4.
				path([x-133,v,x+35,v-29.,x+103,v-24.,x+137,v-39.],IVORY,2.)
		for s in [-1,1]:
			for j in 5:spruce(x+s*(radius-j*11.+12.),bottom-16,1.15-j*.17,a)
			if bottle:twig(x+s*(radius+25),bottom-.0,1.79,s)
		rect(0,bottom-12,1536,h-bottom+12,a)
		for y in [14,h-35]:
			rect(0,y,1536,8,c)
			rect(0,y+15,1536,2,c)
		txt("Р Е К А" if bottle else "К Л Ю Ч",x,h*.811,103 if bottle else 78,IVORY,head,396)
		txt("С Е В Е Р Н Ы Е    Б Е Р Е Г А" if bottle else "РОДНИКОВАЯ    •    0,75 л",x,h*.89,25 if bottle else 20,c,small,477)
		pressmark(260,h*.41,c)
		txt("СЕВЕРНАЯ ВОДА",260,h*.76,27,c,small)
		for x_0 in [1112]:
			var txt_x=x_0+148
			txt("ПРИРОДНАЯ ВОДА",txt_x,h*.52,27,MILK,head)
			txt("Чистый источник",txt_x,h*.61,29,c,italic)
			txt("Беречь от прямого света",txt_x,h*.74,22,MILK,book)
			txt("Партия  08  /  56",txt_x,h*.814,22,c,small)
			code(x_0+73,h*.214,155,77,46)
	func markings():
		draw_set_transform(Vector2(1536,1664))
		rect(0,0,512,944,INK)
		rect(14,24,484,234,MILK)
		txt("12  10  25   Б",256,123,70,INK,condensed,433)
		txt("М   07    3А",256,209,62,INK,condensed)
		txt("ЛЕСНАЯ   1 л",256,479,51,LINEN,small)
		path([86,408,157,352,216,392,290,303,421,408],LINEN,11.)
		rect(12,496,488,430,"80633e")
		for x in [46,467]:rect(x,520,3,377,MILK)
		for y in [520,894]:rect(46,y,422,4,MILK)
		pressmark(256.,630.,MILK)
		txt("З А П А С",256,763,64,MILK,head)
		txt("ОБРАЗЕЦ    /    № 76",256,834,31,LINEN,small)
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
		for k in 3:tin(k)
		for k in 2:drink(k)
		river(true);river(false)
		markings()

func _initialize():call_deferred("run")
func run():
	if DisplayServer.get_name()=="headless":quit(2);return
	var view=SubViewport.new()
	view.size=Vector2i(2048,2608)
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
	var paints=[Rect2i(0,0,2048,384),Rect2i(0,384,2048,384),Rect2i(0,768,2048,384),Rect2i(0,1152,1024,512),Rect2i(1024,1152,1024,512),Rect2i(0,1664,1536,560),Rect2i(0,2224,1536,384),Rect2i(1536,1664,512,944)]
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
	if not errors and color.save_png("res://finishes/provisions.png")!=OK:quit(2);return
	if path:
		color.resize(728,927,Image.INTERPOLATE_LANCZOS)
		color.save_jpg(path+"/press72.jpg",.97)
	print("RESULT ",paints.size()," checks, ",errors," failures")
	quit(1 if errors>0 else 0)
