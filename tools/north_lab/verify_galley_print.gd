extends "res://verify_pressroom.gd"
# Original can illustrations and material studies. No off-line source images.
class Lithograph extends Press:
	var dice=RandomNumberGenerator.new()
	const DECK="243d40"
	const OLIVE="435647"

	func rosette(x,y,r,ink):
		for i in 18:
			var angle=TAU*i/18.
			edge(x+cos(angle)*r*.82,y+sin(angle)*r*.82,x+cos(angle)*r,y+sin(angle)*r,ink,2)

	func coast_mark(x,y,light,ink):
		circle(x,y,37,ink)
		circle(x,y,33,light)
		circle(x+6,y-11,12,ink)
		poly([x-28,y+7,x-17,y-9,x-12,y-3,x-6,y-19,x+8,y+1,x+17,y-9,x+29,y+7],ink)
		for i in 3:slab(x-22+i*4,y+11+i*4,44-i*8,2,ink)

	func label(recipe):
		var cream="ead5a6"
		var shadow=["592827","244333","293b51"][recipe]
		var main=["a74833","4e724c","b76c36"][recipe]
		var trim=["dfa654","c5b665","daa548"][recipe]
		var name_=["ГОВЯДИНА","ГОРОШЕК","КИЛЬКА"][recipe]
		var subtitle=["ТУШЁНАЯ","ЗЕЛЁНЫЙ","В МАСЛЕ"][recipe]
		slab(0,0,1024,256,shadow)
		slab(0,14,1024,228,main)
		for i in [18,26,228,236]:slab(0,i,1024,3,trim)
		# Two complete faces with seams and factory stamps between them.
		for f in 2:
			var x=f*512
			poly([x,172,x+86,94,x+141,129,x+184,85,x+312,142,x+407,81,x+512,172,x+512,222,x,222],shadow)
			slab(x,210,512,7,trim)
			var c=x+162.
			circle(c,127,100,shadow)
			circle(c,127,94,cream)
			circle(c,127,84,trim)
			circle(c,127,79,cream)
			match recipe:
				0:
					poly([c-73,84,c-53,98,c-25,95,c-15,81,c+14,81,c+24,95,c+53,98,c+73,84,c+64,104,c+33,115,c+27,151,c+16,174,c-16,174,c-27,151,c-33,115,c-64,104],shadow)
					poly([c-12,86,c+12,86,c+3,112,c,136,c-5,111],cream)
					for p in [-19,19]:circle(c+p,121,3,cream)
					slab(c-19,150,38,17,main)
					for p in [-10,10]:circle(c+p,156,3,shadow)
				1:
					poly([c-67,150,c-48,121,c-11,103,c+29,97,c+51,81,c+65,69,c+55,119,c+21,148,c-18,161,c-46,159],shadow)
					for i in 5:
						var xx=c-43+i*21
						var yy=142.-i*6.1-i*i*1.37
						circle(xx,yy,12,cream)
						circle(xx,yy,9,main)
					poly([c-27,95,c-49,90,c-53,65,c-32,74],main)
					poly([c-8,94,c+5,72,c+33,71,c+17,86],main)
				2:
					poly([c-65,96,c-37,112,c-4,96,c+29,101,c+61,125,c+22,149,c-4,152,c-37,134,c-65,152,c-54,125],shadow)
					poly([c-6,102,c-16,86,c+19,97],shadow)
					poly([c-32,121,c-4,107,c+15,109,c-6,113],cream)
					circle(c+33,119,6,cream)
					circle(c+33,119,3,shadow)
					for j in 3:edge(c-26+j*17,164,c-9+j*17,160,main,4)
			slab(x+252,74,200,107,cream)
			slab(x+252,171,200,12,trim)
			middle(x+352,121,name_,35,shadow)
			middle(x+352,159,subtitle,24,main)
			middle(x+355,206,"325 г   /   "+["12","04","08"][recipe],19,cream)
			for i in 3:edge(x+258,53+i*4,x+448,53+i*4,trim,2)
			for j in 7:
				slab(x+477,53+j*24,17 if j%2 else 21,3,cream)
				slab(x+477,60+j*24,15,2,cream)
			edge(x+8,11,x+8,242,"19181866",3)
			edge(x+11,11,x+11,242,"fff2d281",1)
		# Creases at the label join and rolled metal edges, not uniform grit.
		for r in 31:
			var x=dice.randf_range(0.,1024.)
			var y=dice.randf_range(20.,49.) if r%2 else dice.randf_range(215.,246.)
			edge(x,y,x+dice.randf_range(14.,83.),y+dice.randf_range(-3.,3.),"301d1a27" if r%3 else "ffedba44",1.8)

	func hairline(x,y,span,dy,a,b,w):
		edge(x,y,x+span,y+dy,a,w)
		edge(x,y+1.,x+span,y+dy+1.,b,w*.67)

	func brushed(cell):
		slab(0,0,256,256,["dcddd9","c8c7bd","babbba","ebe8d8"][cell])
		for i in 24:
			var y=dice.randf_range(-16.,254.)
			slab(0,y,256,16.,"fff6db12" if i%2 else "1e2c410f")
		if cell==1:
			# Nested stamping channels, applied to either face of the lid.
			for rad in [36.,69.,96.,111.]:
				draw_arc(Vector2(128,128),rad,0.,TAU,72,Color("35372e9d"),4.)
				draw_arc(Vector2(127,127),rad-1.,0.,TAU,72,Color("f9f2d8ec"),2.)
			middle(128,125,"07 • 21",17,"625d4c")
			middle(128,144,"16",16,"625d4c")
		for j in 56:
			var x=dice.randf_range(-61.,232.)
			var y=dice.randf_range(0.,255.)
			var slope=dice.randf_range(-1.,1.) if j%7 else dice.randf_range(-22.,22.)
			hairline(x,y,dice.randf_range(14.,166.),slope,"1319232b","ffffdc5e",1.25)

	func handle(cell):
		slab(0,0,256,256,"d0b792" if cell==4 else "dedcd5")
		if cell==4:
			for i in 32:
				var points=PackedVector2Array()
				var phase=2.*cos(i*.236)
				var w=dice.randf_range(1.4,8.6)
				for j in 19:
					var y=j*15.
					var bend=sin(y*.024+phase)+.567*sin(y*.05+phase)
					points.append(Vector2(i*8.+bend*3.317+sin(i*4.5),y))
				draw_polyline(points,Color("5924118a" if i%3 else "ffeaba72"),w)
		elif cell==6:
			for i in 9:
				var x=i*26+15
				hairline(x,0,1,256,"32353c43","ffffff55",4.)
		else:
			for i in 9:
				var x=i*26.
				var y=dice.randf_range(11.,255.)
				hairline(x,y,25.,7.,"35272429","fbeccc43",1.8)
		for i in 7:
			slab(i*6,0,6,256,Color(0.,0.,0.,.13-i*.018))
			slab(256-(i+1)*6,0,6,256,Color(1.,.95,.87,.168-i*.019))

	func broth(k):
		var base=["a45638","899533","a8542d","a28341"][k-8]
		var ink=["e4a859","f5d676","f79637","d8bf7f"][k-8]
		slab(0,0,256,256,base)
		for i in 31:
			var x=dice.randf_range(-14.,234.)
			var y=dice.randf_range(-12.,232.)
			poly([x,y,x+11,y-5,x+49,y+5,x+72,y+24,x+50,y+23,x+21,y+30,x-14,y+12],ink+("38" if i%2 else "51"))
		for i in 9:
			var point=Vector2(dice.randf_range(41,216),dice.randf_range(46,176))
			draw_arc(point,17.+2*i,1.48,3.24,11,Color("f5e1a185"),1.67)

	func green_glass():
		# Narrow bands on the mouth-blown green bottle pick up the light
		# along its length. Darker density at the foot and shoulder.
		slab(0,0,256,256,"516d54")
		for x in 64:
			var u=float(x)/64.
			var a=.21+.16*cos(TAU*(u+.24))+.08*sin(10.*u*PI)
			slab(x*4,0,4,256,Color(.037,.129,.133,a))
		for x in [11,112,152,206]:
			var u=dice.randf_range(1.,3.)
			slab(x,0,u+1.,256,"b0d18e50")
			slab(x+u,0,3.,256,"d2e0c329")
			slab(x+5,0,7.,256,"fffdd715")
		for i in 19:
			slab(0,i*3.,256,3.,Color(.21,.32,.24,.67-i*.033))
			slab(0,256.-(i+1)*3.,256,3.,Color(.04,.13,.11,.62-i*.031))
		for x in [66,128,198]:
			slab(x,21,1.,212.,"1c292878")
			slab(x+1,20,1.,212.,"99bfb980")
		poly([100,33,102,30,115,30,116,58,111,62,103,62],"ffffd95a")
		poly([198,104,201,119,200,171,197,155],"e0f1c225")

	func maker(k):
		if k==12:
			slab(0,0,256,256,"414f47")
			slab(10,12,236,230,"263f3d")
			slab(14,17,228,220,"657264")
			circle(128,101,74,"384539")
			circle(128,101,67,"bda064")
			circle(128,101,56,"7c8a75")
			poly([70,135,94,77,111,92,138,55,151,82,161,79,186,135],DECK)
			poly([110,97,138,55,149,87,137,80,132,91,126,86],PAPER)
			middle(128,209,"СЕВЕР",34,"e6cb8a")
		elif k==13:
			slab(0,0,256,256,"a93b23")
			slab(0,7,256,28,"c34f23")
			slab(0,10,256,3,GOLD_TINT)
			poly([0,162,52,112,85,139,124,84,208,159,240,127,256,133,256,256,0,256],"772f24")
			circle(128,98,58,"e9bf73")
			poly([117,143,96,133,92,108,115,119,104,88,119,102,131,66,158,99,164,122,142,141],"a64b24")
			poly([118,135,127,98,139,137],"f4d587")
			middle(128,199,"ИСКРА",36,"f2d99a")
			slab(0,211,256,3,GOLD_TINT)
		elif k==14:
			slab(0,0,256,256,"eadfbc")
			for y in [30,42,54,66,82,94,109,121]:slab(32,y,201 if y%3 else 167,5,"75533d")
			for i in 39:slab(33+i*5,152,1+(i*17%4),51,"302d23")
			middle(128,228,"73 • 068",17,"372d25")
		else:
			slab(0,0,256,256,"bebdb7")
			for i in range(6,244,13):slab(0,i,256,11,"a9afa7")
			coast_mark(128,117,"605f56","bcc1bb")
			middle(128,186,"07",26,"615e56")

	const GOLD_TINT="e1be77"

	func _draw():
		dice.seed=130348+kind*3467
		if kind>=16:label(kind-16)
		elif kind<3 or kind==7:brushed(3 if kind==7 else kind)
		elif kind<=6:handle(kind)
		elif kind<11:broth(kind)
		elif kind==11:green_glass()
		else:maker(kind)

func _initialize():call_deferred("bake")

func bake():
	var path=OS.get_environment("NORTH_QA_PROOF")
	if path.is_empty() or DisplayServer.get_name()=="headless":quit(2);return
	var v=SubViewport.new()
	v.disable_3d=true
	v.render_target_update_mode=SubViewport.UPDATE_DISABLED
	root.add_child(v)
	var art=Lithograph.new()
	v.add_child(art)
	var pigment=Image.create(1024,1024,false,Image.FORMAT_RGB8)
	var labels=Image.create(1024,768,false,Image.FORMAT_RGB8)
	for j in 19:
		v.size=Vector2i(256,256) if j<16 else Vector2i(1024,256)
		art.kind=j
		art.queue_redraw()
		v.render_target_update_mode=SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		var card=v.get_texture().get_image()
		card.convert(Image.FORMAT_RGB8)
		if j<16:pigment.blit_rect(card,Rect2i(Vector2i.ZERO,v.size),Vector2i(j%4,j/4)*256)
		else:labels.blit_rect(card,Rect2i(Vector2i.ZERO,v.size),Vector2i(0,(j-16)*256))
	v.queue_free()
	var relief=Image.create(1024,1024,false,Image.FORMAT_RGBA8)
	for i in 16:
		var rough=[.39,.37,.48,.52,.69,.59,.84,.28,.51,.43,.445,.212,.48,.57,.76,.42][i]
		var metal=[.66,.59,.61,.01,.02,.15,.0,.74,.0,.0,.0,.0,.19,.02,.0,.58][i]
		var gain=[.19,.39,.41,.14,.49,.31,.64,.13,.44,.24,.21,.18,.21,.18,.06,.26][i]
		var u=i%4*256
		var v0=int(i/4)*256
		for y in range(v0,v0+256):
			for x in range(u,u+256):
				var g=pigment.get_pixel(x,y).g
				var dx=pigment.get_pixel(maxi(x-1,u),y).g-pigment.get_pixel(mini(x+1,u+255),y).g
				var dy=pigment.get_pixel(x,mini(y+1,v0+255)).g-pigment.get_pixel(x,maxi(y-1,v0)).g
				var normal=Vector3(dx*gain,dy*gain,1.).normalized()
				relief.set_pixel(x,y,Color(normal.x*.5+.5,normal.y*.5+.5,rough-.122*(g-.5),metal))
	var n=0
	for item in [["galley",pigment],["galley_nr",relief],["tin_ink",labels]]:
		if item[1].save_png(path.path_join(item[0]+".png"))!=OK:break
		print("PASS  pantry plate ",item[0])
		n+=1
	await process_frame
	print("RESULT ",n," checks, ",3-n," failures")
	quit(0 if n==3 else 1)
