extends "res://verify_pressroom.gd"
# Original labels and surface plates for the near camera. Run once on
# Forward+ in a disposable review tree. Only the prints ship in the game.
class FieldPrint extends Press:
	const P=preload("res://coast_plan.gd")
	const Chart=preload("res://coast_chart.gd")
	var terrain
	var rng=RandomNumberGenerator.new()

	func map_sheet():
		# Keep the same north, coast, highway junctions and elevations that
		# the large map uses. The folded paper is a static regional sheet.
		slab(0,0,896,624,"d4c19a")
		slab(4,4,888,616,"e7d7af")
		slab(25,33,644,554,DEEP)
		draw_texture_rect(terrain.relief,Rect2(27,35,640,550),false)
		var offset=Vector2(-131,-87)
		for x in 8:
			edge(27+x*80,35,27+x*80,585,"243e3340",1)
			middle(67+x*80,26,Chart.LETTERS[x],16,DEEP)
			middle(67+x*80,603,Chart.LETTERS[x],14,DEEP)
		for y in 7:
			edge(27,35+y*80,667,35+y*80,"243e3340",1)
			middle(14,80+y*80,str(y+1),14,DEEP)
		for width in [7.1,3.82]:
			for road in terrain.roads:
				var v=PackedVector2Array()
				for q in road:v.append(q+offset)
				draw_polyline(v,Color("463822" if width>5. else "fff2c3"),width,true)
		for i in terrain.stops.size():
			var stop=terrain.stops[i]+offset
			var fuel=P.SITES[i][1]=="fuel"
			circle(stop.x,stop.y,6. if fuel else 7.,PAPER)
			circle(stop.x,stop.y,4.6 if fuel else 5.3,RUST if fuel else DEEP)
		slab(684,33,188,554,DEEP)
		slab(686,35,184,550,PAPER)
		slab(694,43,168,192,"27484a")
		circle(777,102,44,SUN)
		poly([694,143,745,91,772,103,798,79,843,145,862,151,862,180,694,180],REEF)
		poly([694,120,765,151,827,107,862,124,862,184,694,184],SEA)
		poly([694,170,732,151,776,161,801,181,830,186,862,169,862,200,694,200],DEEP)
		gull(800,67,21,DEEP);gull(830,76,12,DEEP)
		middle(778,225,"ТИШИНА",31,PAPER)
		middle(778,273,"СЕВЕРНЫЙ",23,DEEP)
		middle(778,303,"БЕРЕГ",25,RUST)
		edge(698,315,856,315,DEEP,2)
		poly([778,350,756,415,778,401],RUST)
		poly([778,350,800,415,778,401],DEEP)
		middle(778,348,"С",19,DEEP)
		slab(708,447,46,4,DEEP);word(765,457,"ТРАССА",17,DEEP)
		circle(731,484,6,RUST);word(765,490,"АЗС",17,DEEP)
		# 40 pixels represent 1 km on the front plate.
		slab(716,519,122,9,DEEP)
		slab(757,520,40,7,PAPER)
		for i in 4:middle(718+i*40,546,str(i),14,DEEP)
		middle(778,572,"КМ",16,DEEP)
		for x in [224,448,672]:
			slab(x-4,3,5,618,"725b3b42")
			slab(x+1,3,3,618,"fff9d786")
		slab(4,310,888,3,"7965513b");slab(4,313,888,2,"fff9dc88")
		for i in 16:
			var x=rng.randf_range(5,887)
			edge(x,4,x+7,10,"9674414b",1.)
			edge(x,620,x-4,612,"96744152",2.)

	func board(k):
		slab(0,0,256,256,["efece1","c3c6bd","bb9373","ced1bb","73523f","d7a870","edc686","ecebcf","823433","965136","e8e4d1","9dbdc2","284d64","e4dfc5","ae4632","242f30"][k])
		match k:
			0,1,2,3,10,11:
				# Broad soft wear, brushed steel or the occasional pulled thread.
				if k==3 or k==10:
					for x in range(0,256,4):
						edge(x,0,x+4,256,"5a483316",1.)
						edge(0,x,256,x+2,"fffef338",2.)
					for y in [18,24,224,231]:slab(0,y,256,3,"8165433b" if k==3 else "a3977931")
				if k==11:
					for x in [32,47,76,128,186,194,209]:slab(x,0,7 if x==47 else 3,256,"f9fff583")
					for y in [24,29,204,211]:slab(0,y,256,2,"344e5659")
				for j in 52:
					var x=rng.randf_range(-22,239)
					var y=rng.randf_range(4,247)
					var extent=rng.randf_range(15,94) if k==1 else rng.randf_range(6,31)
					edge(x,y,minf(254,x+extent),y+rng.randf_range(-.7,.7 if k==1 else 6),"30271822" if j%3 else "fffde84e",rng.randf_range(1,2.8))
				if k==2:
					for y in [16,239]:
						for x in range(10,250,12):edge(x,y,x+6,y+1,"efe1b3bb",2.)
			4,5:
				# Irregular sheets of bark with a few long split fibres.
				for band in 22 if k==4 else 36:
					var x=band*(12 if k==4 else 7)
					var c=["3c302a","9c7556","4e352a","987456","b3986b","53433a"][band%6] if k==4 else ["8453313a","c790536f","ffdda86a","ffecbb6e"][band%4]
					var px=x
					for j in 9:
						var xx=x+sin(j*.64+band*4)*(5.3 if k==4 else 2.62)+rng.randf_range(-1,1)
						if j%7!=3 or band%2:edge(px,j*29,xx,(j+1)*29,c,rng.randf_range(1.2,10.5 if k==4 else 3.4))
						px=xx
				if k==4:
					for j in 61:
						var x=rng.randf_range(-6,254)
						var y=rng.randf_range(-4,235)
						slab(x,y,rng.randf_range(4,13),rng.randf_range(6,23),"ceb48488" if j%3 else "291f1ca8")
			6:
				for i in 19:
					var rad=5+i*7.+3.*cos(i*.91)
					var v=PackedVector2Array()
					for j in 35:
						var d=TAU*j/34.
						v.append(Vector2(122,131)+Vector2(cos(d),sin(d))*(rad+3.*sin(d*4+i*.22)+.93*cos(j*3.)))
					draw_polyline(v,Color("8c562898" if i%3 else "b87b41a9"),1.8)
				for i in 4:
					var dir=Vector2.from_angle(.34+i*1.497)
					var p=Vector2(128.,128.)+dir*126.
					var q=p-dir*(48.+i*12.)
					draw_line(p,q,Color("47332c"),3.)
					draw_line(q,p-dir*90.+dir.orthogonal()*7.,Color("47332c"),1.)
			7:
				for i in 46:
					var x=rng.randf_range(-16,246)
					var y=rng.randf_range(-3,220)
					var w=rng.randf_range(3.,14.)
					poly([x,y,x+w,y+6,x+w*.28,y+38,x-w*.49,y+17],"996f422b" if i%4 else "feef9d57")
				# Warm shoulders and short streaks of variable length running
				# from each end. The centre keeps more of the cultivar tint.
				for kx in 15:
					var x=rng.randf_range(11.,245.)
					var y=rng.randf_range(52.,126.)
					var w=rng.randf_range(3.,24.)
					poly([x-w,5.,x+w*.43,5.,x+w*.27,37.,x-w*.17,y,x-w*.44,y*.61],"b45b2939")
					poly([x+w*.2,251.,x-w*.63,244.,x-w*.57,219.,x,234.-y*.51],"81583231")
				for i in 52:
					var x=rng.randf_range(13.,243.)
					var y=rng.randf_range(9.,247.)
					for j in 3:
						var a=x+rng.randf_range(-7.,7.)
						var b=y+rng.randf_range(-6.,6.)
						var r=rng.randf_range(.4,1.61)
						circle(a,b,r,"6e472a63" if j>0 else "fdf4c4b1")
						if r>1.22:circle(a+1.,b-1.,.61,"f6cca59a")
			8,9:
				for i in 32:
					var x=rng.randf_range(-42.,223.)
					var y=rng.randf_range(0.,242.)
					poly([x,y,x+49,y-7,x+92,y+4,x+71,y+16,x+41,y+25,x+28,y+16],(["d166558a","59252584","d3493f7a"] if k==8 else ["5628178a","cd7236ad","62301c95"])[i%3])
				if k==8:
					poly([0,41,71,79,116,146,184,147,255,186,255,203,181,160,116,154,112,219,107,152,68,90,0,65],"e1a881")
					poly([0,42,71,79,102,129,65,88,0,60],"f4c9a2")
					edge(67,86,151,16,"cf977b",4.)
					edge(187,156,143,246,"d98466",7.)
				else:
					for x in [5,57,107,159,211,258]:
						edge(x,0,x-57,256,"592a1cbd",13.)
						edge(x-1,17,x-41,171,"2f221795",5.)
						edge(x+6,12,x-47,247,"ee9a5276",3.)
					for i in 23:
						var x=rng.randf_range(4,230)
						var y=rng.randf_range(11,226)
						edge(x,y,x+11,y-4,"efaf66a7",2.)
			12:
				slab(0,12,256,232,"dbdfc6")
				slab(0,24,256,208,"3d757c")
				circle(119,97,55,"efd18c")
				poly([0,117,53,65,84,98,139,51,177,91,209,72,256,121,256,175,0,175],HAZE)
				poly([0,141,83,119,153,134,204,92,256,130,256,220,0,220],DEEP)
				for i in 3:edge(33,142+i*7,205-i*18,142+i*7,REEF,2.)
				middle(128,203,"КЛЮЧ",41,PAPER)
			13:
				slab(0,9,256,11,RUST)
				slab(0,32,256,56,"365958")
				middle(128,73,"АПТЕКА",32,PAPER)
				middle(128,136,"N° 07",34,DEEP)
				edge(30,147,220,147,SEA,3)
				for i in 4:slab(30,161+i*13,180-15*(i%3),4,"59605a")
				slab(0,226,256,12,RUST)
			14:
				draw_rect(Rect2(13,13,230,230),Color(PAPER),false,3.)
				circle(128,95,60,PAPER)
				for i in 3:
					var d=Vector2.from_angle(TAU*i/6.)*48.
					draw_line(Vector2(128,95)-d,Vector2(128,95)+d,Color(SEA),21.)
				slab(124,62,8,66,PAPER)
				middle(128,207,"АПТЕЧКА",32,PAPER)
			15:
				draw_rect(Rect2(10,10,236,236),Color("cdb875"),false,4.)
				for i in 9:slab(27+23*i,20,6,24 if i%2==0 else 13,"ead493")
				middle(128,126,"ЗАРЯ",47,"dec588")
				middle(128,196,"04 • 76",29,"e2dcc5")

	func _draw():
		rng.seed=93210
		if kind==16:map_sheet()
		else:
			rng.seed+=kind*9137
			board(kind)

func _initialize():call_deferred("bake_tools")
func bake_tools():
	if DisplayServer.get_name()=="headless":quit(2);return
	var v=SubViewport.new()
	v.disable_3d=true
	v.render_target_update_mode=SubViewport.UPDATE_DISABLED
	root.add_child(v)
	var art=FieldPrint.new()
	art.terrain=FieldPrint.Chart.new()
	art.terrain.prepare()
	while not art.terrain.advance(8000):await process_frame
	v.add_child(art)
	var path=ProjectSettings.globalize_path("res://../proof/")
	var n=0
	for plate in ["field_material","inland_chart"]:
		# Clip all brush strokes to a cell before joining the atlas. A wide
		# bark stroke must never bleed onto gauze or into the neighbouring cut.
		var im=Image.create(1024,1024,false,Image.FORMAT_RGB8)
		for j in (16 if n==0 else 1):
			art.kind=j if n==0 else 16
			v.size=Vector2i(256,256) if n==0 else Vector2i(896,624)
			art.queue_redraw()
			v.render_target_update_mode=SubViewport.UPDATE_ONCE
			await RenderingServer.frame_post_draw
			var card=v.get_texture().get_image()
			card.convert(Image.FORMAT_RGB8)
			if n==0:im.blit_rect(card,Rect2i(0,0,256,256),Vector2i(j%4,j/4)*256)
			else:im=card
		if im.save_png(path+plate+".png")!=OK:break
		print("PASS  field print ",plate)
		n+=1
		if plate=="field_material":
			var relief=Image.create(1024,1024,false,Image.FORMAT_RGB8)
			for i in 16:
				var roughness=[.59,.38,.772,.92,.91,.78,.722,.621,.456,.57,.93,.34,.59,.8,.71,.67][i]
				var gain=[.16,.15,.45,.36,1.12,.57,.45,.33,.48,.54,.52,.23,.24,.27,.22,.32][i]
				for y in range(int(i/4)*256,int(i/4+1)*256):
					for x in range(i%4*256,i%4*256+256):
						var r=im.get_pixel(x,y).g
						var dx=im.get_pixel(maxi(x-1,0),y).g-im.get_pixel(mini(x+1,1023),y).g
						var dy=im.get_pixel(x,min(y+1,1023)).g-im.get_pixel(x,max(y-1,0)).g
						var normal=Vector3(dx*gain,dy*gain,1.).normalized()
						relief.set_pixel(x,y,Color(normal.x*.5+.5,normal.y*.5+.5,roughness-.15*(r-.5)))
			if relief.save_png(path+"field_material_nr.png")!=OK:break
			print("PASS  local relief and roughness")
	v.queue_free()
	await process_frame
	print("RESULT ",n+1," checks, ",2-n," failures")
	quit(0 if n==2 else 1)
