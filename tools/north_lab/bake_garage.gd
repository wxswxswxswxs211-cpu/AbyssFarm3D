extends SceneTree
# The coastal depots stock fuel tins, grey replacement parts and a small
# series of imported engines. Keep one sheet for all the stamped plates.
const Office=preload("res://bake_supplies.gd")
class Press extends Office.Press:
	const K="172128"
	const PALE="dfdfcf"
	const NAVAL="1f3846"
	const OCHRE="e1a33b"
	const OX="ab3928"
	const FOIL="aeb3b0"

	func shore(x,y,u,c):
		for j in 3:
			var v=y+u*(.34*j-.36)
			fill([x-1.2*u,v,x,v-.47*u,x+1.2*u,v,x+1.2*u,v+.205*u,x,v-.235*u,x-1.2*u,v+.205*u],c)
	func border(x,y,w,h,c,t=3):
		path([x,y,x+w,y,x+w,y+h,x,y+h,x,y],c,t)
	func jug(x,num):
		var tone=OX if num==1 else "4f5a38"
		rect(x,0,736,480,MILK)
		rect(x,0,736,20,tone)
		rect(x,460,736,20,tone)
		rect(x+16,32,704,122,K)
		shore(x+89,102,41,MILK)
		txt("ПРИБОЙ",x+162,126,94,MILK,head,386,0.)
		txt("ГСМ",x+649,91,38,OCHRE,small)
		txt("1981",x+649,127,29,PALE,condensed)
		rect(x+16,163,704,6,K)
		rect(x+17,174,699,213,tone)
		rect(x+522,175,194,208,PALE)
		txt("БЕНЗИН",x+270,313,112,IVORY,small,454)
		txt("Д О Р О Ж Н А Я   С Е Р И Я",x+270,358,29,IVORY,small)
		txt(str(num),x+594,343,188,K,head)
		txt("Л",x+674,341,42,K,small)
		txt("Т О П Л И В О    /    З А П А С",x+23,434,32,K,small,466.,0.)
		txt("КН–0"+str(num),x+619,436,36,K,condensed)
	func warning():
		rect(1472,0,576,480,"eadfc1")
		border(1490,16,540,446,K,5)
		path([1760,33,1908,181,1760,329,1612,181,1760,33],OX,13)
		fill([1710,213,1701,170,1721,194,1737,157,1733,118,1758,133,1762,86,1794,131,1802,170,1823,147,1816,203,1796,223,1733,223],K)
		rect(1693,232,134,9,K)
		txt("3",1761,289,46,K,small)
		txt("ОГНЕОПАСНО",1760,395,57,OX,small)
		txt("Б Е Р Е Ч Ь   О Т   О Г Н Я",1760,439,26,K,small)
	func cell():
		rect(0,512,1200,480,K)
		rect(15,527,1170,450,NAVAL)
		border(15,528,1170,447,FOIL,6)
		for j in 7:
			var x=47+23*j
			fill([x,554,x+17,554,x+100,697,x+83,697],OX if j>2 else OCHRE)
		txt("СЕВЕР–60",317,695,182,IVORY,small,818.,0.)
		rect(48,721,1098,9,OX)
		rect(48,743,1098,123,PALE)
		txt("12 V     60 Ah    540 A",592,844,106,K,condensed)
		txt("6 С Т – 6 0    /    С Т А Р Т Е Р Н А Я",46,937,34,PALE,small,660.,0.)
		code(761,882,376,73,2573)
		rect(1216,512,832,224,"deb747")
		for j in 4:
			var c=1311+j*145
			ring(c,615,61,K,6)
			if j==0:
				fill([c-26,624,c+8,565,c+4,608,c+29,608,c-13,668,c-6,624],K)
			elif j==1:
				path([c-50,595,c-38,626,c-11,626,c,608,c+11,626,c+38,626,c+50,595,c-50,595],K,7)
			elif j==2:
				dot(c,613,27,K)
				dot(c-11,612,7,OCHRE);dot(c+11,612,7,OCHRE)
				rect(c-14,631,28,16,K)
			else:
				txt("!",c,643,83,K,head)
			rect(c-48,698,96,6,K)
		txt("Pb",1921,640,90,K,small)
		txt("RECYCLE",1921,701,26,K,small)
		rect(1216,760,832,232,PALE)
		rect(1224,769,225,210,OX)
		shore(1336,890,70,IVORY)
		txt("ИСКРА",1743,902,133,K,head,520.)
		txt("4  ×  М 1 4    /    С Е Р И Я  0 7",1743,959,39,NAVAL,condensed,495.)
	func names():
		for i in 4:
			var x=i%2*1024
			var y=1024+int(i/2.)*256
			var c=["28443f","204549","782c22","273744"][i]
			rect(x,y,1024,240,FOIL)
			rect(x+9,y+8,1006,224,K)
			border(x+20,y+20,984,200,FOIL)
			rect(x+40,y+34,567,172,c)
			shore(x+128,y+135,55,PALE)
			txt("БЕРЕГ",x+397,y+158,111,PALE,small,340.)
			txt(["1600","V6","V8","V12"][i],x+801,y+179,164,IVORY,italic,328.)
			for u in [43,979]:dot(x+u,y+121,8,FOIL)
		rect(0,1536,848,236,FOIL)
		border(13,1549,822,210,K,6)
		txt("З А В О Д    №  1 1    /    С Б О Р К А",426,1610,38,K,small)
		txt("BA  293 • 04–781",426,1713,77,K,condensed)
		rect(0,1792,848,256,"daa543")
		for x in [14,758]:
			for j in 4:
				var y=1800+58*j
				fill([x,y,x+77,y+23,x+77,y+51,x,y+29],INK)
		txt("ВНИМАНИЕ",426,1920,96,K,small,595.)
		txt("Г О Р Я Ч А Я   Ж И Д К О С Т Ь",426,1996,32,K,small)
		for i in 2:
			var y=1536+256*i
			rect(896,y,1152,242,"151717")
			txt(["С Е В Е Р Н Ы Й   П У Т Ь","205 / 65  R 15   •   94 H"][i],1472,y+180,158,PALE,small,1080.)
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
		rect(0,0,2048,2048,K)
		jug(0,1)
		jug(736,2)
		warning()
		cell()
		names()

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
	if not errors and color.save_png("res://finishes/garage_plate.png")!=OK:quit(2);return
	if path:
		color.resize(806,806,Image.INTERPOLATE_LANCZOS)
		color.save_jpg(path+"/plate74.jpg",.97)
	print("RESULT ",paints.size()," checks, ",errors," failures")
	quit(1 if errors>0 else 0)
