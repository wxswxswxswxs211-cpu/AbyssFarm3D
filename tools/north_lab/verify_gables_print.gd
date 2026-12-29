extends "res://verify_pressroom.gd"
# Original four-colour harbour murals. Each lives on one solid end wall.
class Mural extends Press:
	const RED="b55336"
	const NIGHT="1d3a41"
	const MILK="e1d2ac"
	const WATER="357173"
	const GOLD="dd9e45"
	const PEAK="779791"
	const FOREST="31564e"
	const CLOUD="b2bfac"

	func fir(x,y,w,h,col):
		slab(x-w*.027,y-h*.71,w*.054,h*.71,col)
		for k in 4:
			var side=w*(.26+.093*k)
			var top=y-h*(1.-.165*k)
			poly([x,top,x+side,top+.451*h,x+side*.28,top+.40*h,x,top+.435*h,x-side,top+.468*h],col)

	func sea(level,ink1,ink2):
		slab(0,level,512,512-level,ink1)
		for j in 6:
			var y=level+(512.-level)/6.*j
			for k in 5:
				var x=-72.+134*k+20.*cos(j*2.35)
				poly([x,y+16,x+32,y+7,x+88,y+1,x+125,y+6,x+82,y+6,x+52,y+10,x+34,y+16],ink2)

	func beacon():
		slab(0,0,512,512,PEAK)
		poly([0,0,413,0,190,233,0,291],WATER)
		circle(318,202,136,RED)
		circle(318,202,105,GOLD)
		poly([0,294,81,230,164,255,221,224,282,252,381,229,458,242,512,208,512,329,0,340],CLOUD)
		poly([0,300,92,270,156,276,187,254,269,286,346,289,385,268,443,288,512,249,512,345,0,338],FOREST)
		sea(311,WATER,PEAK)
		poly([0,378,55,349,92,353,148,332,219,337,255,368,353,390,228,431,137,448,74,492,0,501],NIGHT)
		poly([0,378,55,349,92,353,148,332,219,337,252,367,169,357,149,375,98,368,44,392,0,410],FOREST)
		poly([162,115,512,20,512,134,164,131],MILK)
		poly([128,349,153,167,202,167,226,349],MILK)
		for y in [198.,288.]:
			var x=153.-(y-167)*.137
			poly([x,y,355-x,y,359-x,y+38,x-5,y+38],RED)
		poly([193,167,202,167,226,349,207,349],"2b3a3a62")
		for y in [181,242,309]:slab(173,y,9,19,NIGHT)
		slab(140,145,73,24,NIGHT)
		for i in 8:slab(140+10*i,128,3,19,NIGHT)
		slab(136,125,82,4,NIGHT)
		slab(157,93,40,47,NIGHT)
		slab(162,100,30,31,GOLD)
		slab(173,100,13,31,MILK)
		poly([145,96,177,68,210,96],NIGHT)
		slab(175,42,4,33,NIGHT)
		circle(177,45,6,RED)
		for i in 12:
			edge(283-i*5+sin(i)*12,327+i*14,413-i*3,325+i*14,MILK if i%3==0 else GOLD,5)
		gull(301,183,67,NIGHT)
		gull(422,142,54,NIGHT)
		gull(415,226,34,MILK)

	func alpine():
		slab(0,0,512,512,"527674")
		circle(125,126,73,GOLD)
		for row in [[203,55,243],[67,103,240],[55,107,82],[342,111,123],[61,156,142]]:
			slab(row[0],row[1],row[2],6,CLOUD)
		poly([0,213,103,135,174,186,273,75,324,121,348,89,415,164,442,140,512,229,512,447,0,353],MILK)
		poly([0,240,103,135,92,221,159,189,191,215,273,75,250,225,293,180,321,137,348,89,344,174,361,159,415,212,443,140,495,231,512,222,512,382,0,348],PEAK)
		poly([0,210,59,264,97,240,150,289,169,231,198,268,211,245,228,292,279,197,295,228,317,197,356,267,376,239,445,289,512,235,512,374,0,350],WATER)
		poly([0,288,87,311,136,342,187,329,242,334,351,290,415,321,512,271,512,512,0,512],FOREST)
		poly([115,512,263,426,173,394,276,369,227,355,301,336,260,355,309,371,224,396,347,426,243,512],MILK)
		for n in 14:
			fir(359+n*12.,379+19*sin(n*1.71),28,78+81*absf(sin(n*2.378)),FOREST)
		for n in 10:fir(12+16*n,391+43*sin(n*.14),32,79+77*cos(n),NIGHT)
		poly([0,359,179,415,222,462,153,512,0,512],NIGHT)
		poly([282,512,348,417,521,329,520,512],NIGHT)
		for row in [[58,428,139,322],[131,414,69,197],[396,478,113,311],[472,447,152,407]]:
			fir(row[0],row[1],row[2],row[3],NIGHT)
		gull(221,131,41,NIGHT)
		gull(132,58,31,MILK)

	func iron():
		slab(0,0,512,512,"bf6647")
		circle(334,218,157,"da994b")
		circle(334,218,92,MILK)
		poly([0,249,81,236,182,276,294,249,343,258,411,231,512,248,512,304,0,313],PEAK)
		for i in 12:
			var x=i*47
			var h=35 if i%3==2 else 16
			poly([x,307-h,x+42,278-h,x+47,301-h,x+47,320,x,320],FOREST)
			slab(x+7,297-h,21,5,CLOUD)
		sea(302,"4a6a63",CLOUD)
		for x in [36,360]:
			poly([x,379,x+9,216,x+78,216,x+86,379],NIGHT)
			slab(x-11,350,107,34,NIGHT)
			slab(x+13,241,25,108,PEAK)
			slab(x+63,241,5,108,MILK)
		for j in 8:
			var x=j*64
			edge(x,208,x+32,138,NIGHT,9)
			edge(x+32,138,x+64,208,NIGHT,9)
		slab(0,206,512,21,NIGHT)
		slab(0,132,512,11,NIGHT)
		slab(0,222,512,4,MILK)
		for k in 3:
			var x=k*115+26
			slab(x,176,106,27,FOREST)
			slab(x+7,173,92,4,MILK)
			for j in 6:slab(x+8+j*16,183,10,9,MILK)
		for k in 5:edge(0,404+k*22,512,371+k*24,NIGHT if k%2 else GOLD,7)
		gull(99,70,50,MILK)
		gull(203,92,41,MILK)

	func ferry():
		slab(0,0,512,512,CLOUD)
		circle(188,183,132,"d38145")
		for x in [39,378]:
			slab(x,167,12,135,WATER)
			slab(x-20,196,52,35,FOREST)
			edge(x+4,211,x+121,115,WATER,13)
			edge(x-15,195,x+22,147,FOREST,5)
			edge(x+22,147,x+121,115,FOREST,3)
			edge(x+121,115,x+121,188,FOREST,3)
		slab(0,281,512,26,WATER)
		sea(307,"346063",PEAK)
		poly([70,342,128,352,335,329,465,260,440,335,393,402,126,402],RED)
		poly([70,342,128,352,335,329,465,260,452,306,388,369,105,373],NIGHT)
		poly([290,355,357,298,465,260,419,351,366,397],"15353c87")
		slab(137,280,195,51,MILK)
		slab(181,226,139,64,MILK)
		slab(171,228,159,11,NIGHT)
		for j in 6:slab(189+22*j,246,15,24,WATER)
		for j in 8:circle(152+j*22,300,6,NIGHT)
		poly([121,279,112,191,160,191,173,279],RED)
		slab(109,185,51,18,NIGHT)
		slab(123,232,38,11,MILK)
		edge(233,84,233,235,NIGHT,9)
		edge(189,142,273,142,NIGHT,7)
		edge(203,109,260,109,NIGHT,6)
		edge(233,95,322,223,NIGHT,3)
		poly([237,84,294,68,313,80,294,83,237,108],RED)
		edge(99,329,328,329,GOLD,6)
		edge(327,327,455,262,GOLD,6)
		poly([0,404,123,412,239,395,371,404,421,373,512,369,512,378,437,394,382,429,266,417,127,439,0,418],MILK)
		gull(323,172,51,NIGHT)
		gull(80,75,66,MILK)

	func _draw():
		match kind:
			0:beacon()
			1:alpine()
			2:iron()
			3:ferry()
		for i in 2:
			var d=9+i*7
			draw_rect(Rect2(d,d,512-2*d,512-2*d),Color(MILK if i else NIGHT),false,4 if i else 17)
		for row in [[17,17],[494,17],[17,494],[494,494]]:
			circle(row[0],row[1],7,GOLD)

func _initialize():call_deferred("bake")

func bake():
	var folder=OS.get_environment("NORTH_QA_PROOF")
	if folder.is_empty() or DisplayServer.get_name()=="headless":quit(2);return
	var draw=Mural.new()
	var v=SubViewport.new()
	v.size=Vector2i(512,512)
	v.disable_3d=true
	v.render_target_update_mode=SubViewport.UPDATE_DISABLED
	root.add_child(v)
	v.add_child(draw)
	var page=Image.create(1024,1024,false,Image.FORMAT_RGB8)
	var count=0
	for i in 4:
		draw.kind=i
		draw.queue_redraw()
		v.render_target_update_mode=SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		var card=v.get_texture().get_image()
		card.convert(Image.FORMAT_RGB8)
		page.blit_rect(card,Rect2i(0,0,512,512),Vector2i(i%2,i/2)*v.size)
		if card.get_used_rect().size==v.size:count+=1;print("PASS  landmark end wall ",i)
	if page.save_png(folder+"/harbour_paint.png")==OK:count+=1;print("PASS  four end walls")
	v.queue_free()
	await process_frame
	print("RESULT ",count," checks, ",5-count," failures")
	quit(0 if count==5 else 1)
