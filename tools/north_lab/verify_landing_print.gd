extends "res://verify_pressroom.gd"
# Window recesses, curtains and paneled entry doors. Each drawing
# represents a one-metre bay, not a texture to tile over the whole block.
class Joiner extends Press:
	var rng=RandomNumberGenerator.new()

	func relief(x,y,w,h,dark,bright,paint,k=5):
		slab(x,y,w,h,dark)
		slab(x+k,y+k,w-k,h-k,bright)
		slab(x+k,y+k,w-2*k,h-2*k,paint)

	func binding(x,y,width):
		slab(x-3,y-7,width+6,17,"221b18")
		slab(x,y-4,width,10,"936442")
		slab(x,y-2,width,2,"e9c788")

	func curtain(right,outer,gather,length,side,col):
		var edge_x=255 if right else 0
		var n=-1. if right else 1.
		var hem=length
		for j in range(12,-1,-1):
			var t=(j+1)/13.
			var a=edge_x+n*outer*t
			var b=edge_x+n*gather*t
			var d=edge_x+n*side*t
			var shift=7.*cos(j*2.4)
			var y=hem+shift
			var tone=Color(col).darkened(.37+.23*cos(j*2.4+.5))
			poly([edge_x,0,a,0,a-1,67,b,266,d,y,edge_x,y],tone.to_html(false))
			edge(d-n*6,y-17,d,y-17,"eeddcc57",3)
		if gather<.8*outer:binding(mini(edge_x,edge_x+n*gather),266.,gather)

	func brew(x,y):
		slab(x-26,y-12,47,9,"221e19")
		slab(x-19,y-52,37,42,"342b22")
		slab(x-12,y-69,24,22,"1d211b")
		slab(x-12,y-69,22,5,"565346")
		edge(x-15,y-49,x-16,y-24,"615447",3)
		edge(x-9,y-45,x-10,y-15,"4f5146",6)

	func pot(x,y):
		poly([x-31,y-43,x+31,y-43,x+23,y,x-22,y],"5b4030")
		slab(x-34,y-49,68,12,"826046")
		for d in [-1,1]:
			edge(x,y-48,x+d*11,y-123,"383522",3)
			for j in 4:
				var a=x+d*(j*5)
				var b=y-59-j*21
				poly([a,b,a+d*22,b-11,a+d*42,b-6,a+d*33,b-19,a+d*19,b-25,a,b-11],"28332a" if j%2 else "464934")

	func drapes(k):
		slab(0,0,256,512,["202a2c","2f2928","272a25","2e3538","4a4b46","302e2a","242722","262d2a"][k])
		slab(25,113,202,332,"10151335")
		if k in [1,2,5]:
			slab(96,38,88,103,"171712")
			slab(106,48,68,83,"695947")
			poly([106,109,129,78,157,107,174,71,174,127,106,127],"383931")
			slab(33,221,91,181,"1e1a16")
			for i in 4:
				slab(28,219+i*48,102,7,"4c392c")
				for j in 7:
					var x=35+j*11
					var y=229+i*48+rng.randi_range(0,16)
					slab(x,y,8,267+i*48-y,["48362b","2e3932","73594a","42302b"][rng.randi_range(0,3)])
		if k==0:
			curtain(false,87,46,506,74,"e1dfce")
			curtain(true,92,33,489,95,"e5ddc8")
			pot(93,481)
		elif k==1:
			curtain(false,43,25,500,46,"b98762")
			curtain(true,103,72,492,87,"c67a4f")
			brew(163,485)
		elif k==2:
			curtain(false,181,152,518,172,"849e96")
			curtain(true,135,92,496,119,"93aea1")
			for y in [178,185,417,423]:
				slab(0,y,256,4,"b5a47d90")
		elif k==3:
			for y in range(0,346,19):
				slab(0,y,256,12,"756851")
				slab(0,y,256,3,"ae9474")
			for x in [39,214]:
				slab(x,0,2,342,"3c322c")
			slab(0,342,256,12,"a89c81")
			slab(24,347,3,65,"9e9074");circle(25,414,6,"ab9f80")
		elif k==4:
			slab(0,0,256,512,"343f42")
			for j in range(4):
				var x=36+47*j
				slab(x,350,38,131,"444239")
				for i in range(351,481,8):slab(x,i,36,2,"232921")
			pot(168,487)
		elif k==5:
			slab(0,12,256,101,"675e4a")
			slab(0,111,256,12,"928166")
			curtain(true,61,17,468,45,"a09773")
			slab(0,422,256,76,"3d4141")
			brew(104,435)
			slab(164,408,53,29,"464543")
		elif k==6:
			slab(0,0,256,512,"1f2522")
			for j in [0,1]:
				slab(48+j*110,54,96,362,"191b17")
				slab(48+j*110,416,98,8,"3e3931")
			edge(4,201,265,162,"4a382b",44)
			edge(4,183,265,144,"745542",3)
			edge(12,179,257,159,"563f30",7)
			edge(37,27,178,367,"795c44",26)
		else:
			curtain(true,71,45,498,49,"c2cab7")
			curtain(false,59,30,476,33,"c2cab7")
			edge(124,0,124,202,"171c1a",3)
			poly([85,214,117,191,132,191,166,214,167,222,85,222],"856854")
			circle(126,222,8,"85623d")
		slab(0,469,256,23,"77654b96")
		slab(0,466,256,3,"b2ada67b")
		# Recess shadow. Frame and reflected light are rendered separately.
		slab(0,0,26,512,"0a0d10a1")
		slab(228,0,28,512,"0a0d1082")
		slab(0,0,256,45,"0a0d1090")

	func door(k):
		var col=["405860","78604e","526059","573731","736248","444644","546970","635b4b"][k]
		var hi=Color(col).lightened(.24).to_html(false)
		var shadow=Color(col).darkened(.43).to_html(false)
		relief(0,0,256,512,"1e211e","929080",shadow,7)
		relief(7,9,242,503,hi,"131d1e",col,10)
		var pair=k in [2,4,5]
		var bars=k in [0,1,3,4,6]
		for j in range(2 if pair else 1):
			var x=17+111*j
			var w=111 if pair else 222
			if j:slab(x-3,18,6,484,"141815")
			if bars:
				relief(x+12,35,w-24,161,shadow,hi,"202d30",7)
				if k!=4:
					for a in [1,2,3]:
						var xx=x+a*w*.25
						slab(xx-3,41,7,149,col)
						slab(xx-3,41,2,149,hi)
					slab(x+17,103,w-34,8,col)
			if not pair:
				relief(x+13,222,w-26,90,shadow,hi,col,6)
				relief(x+13,347,w-26,110,shadow,hi,col,6)
			elif not bars:
				relief(x+10,34,w-20,351,shadow,hi,col,5)
				slab(x+35,93,45,9,shadow)
			for j2 in 4:
				slab(x+18,425+j2*9,w-36,2,shadow)
				slab(x+18,428+j2*9,w-36,1,hi)
			var knob=x+w-23 if j==0 else x+23
			slab(knob-10,220,20,89,shadow)
			edge(knob,235,knob,282,"161919",14)
			edge(knob,235,knob,282,"8f8369",7)
			edge(knob+2,239,knob+2,268,"dbd4b4",2)
			if j==0:
				for pin in [76,357]:slab(x-8,pin,12,43,shadow)
		if k in [1,2,5,6]:
			var px=55 if k%2 else 162
			slab(px,208,58,76,"3c322c")
			slab(px,205,58,75,"c4b699")
			for j in 6:slab(px+7,221+7*j,rng.randi_range(16,45),2,"756954")
			slab(px+9,203,34,5,"e6dcbd")
			poly([px+37,280,px+58,260,px+58,280],shadow)
		for i in 18:
			var x=rng.randf_range(19.,221.)
			var y=rng.randf_range(383.,497.)
			edge(x,y,x+rng.randf_range(-12.,19.),y+4.,"181c1d40",3)
		slab(0,0,256,31,"13151350")
		slab(0,489,256,23,"211d1952")
		slab(0,499,256,5,"9e927f")

	func _draw():
		rng.seed=76658+kind*907
		if kind<8:drapes(kind)
		else:door(kind-8)

func _initialize():call_deferred("bake")

func bake():
	var folder=OS.get_environment("NORTH_QA_PROOF")
	if folder.is_empty() or DisplayServer.get_name()=="headless":quit(2);return
	var draw=Joiner.new()
	var v=SubViewport.new()
	v.size=Vector2i(256,512)
	v.disable_3d=true
	v.render_target_update_mode=SubViewport.UPDATE_DISABLED
	root.add_child(v)
	v.add_child(draw)
	var page=Image.create(1024,2048,false,Image.FORMAT_RGB8)
	var count=0
	for i in 16:
		draw.kind=i
		draw.queue_redraw()
		v.render_target_update_mode=SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		var card=v.get_texture().get_image()
		card.convert(Image.FORMAT_RGB8)
		page.blit_rect(card,Rect2i(0,0,256,512),Vector2i(i%4,i/4)*v.size)
		if card.get_used_rect().size==v.size:count+=1;print("PASS  apartment panel ",i)
	page.resize(512,1024,Image.INTERPOLATE_LANCZOS)
	if page.save_png(folder+"/landing.png")==OK:count+=1;print("PASS  single apartment print")
	v.queue_free()
	await process_frame
	print("RESULT ",count," checks, ",17-count," failures")
	quit(0 if count==17 else 1)
