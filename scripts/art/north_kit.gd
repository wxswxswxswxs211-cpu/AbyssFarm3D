extends RefCounted
const Field=preload("res://scripts/world/world_scenes.gd")
const Human=preload("res://scripts/art/humanoid.gd")
var db:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/north/region.json"))
const goods={"glow":"荧光棒","flask":"水壶","compass":"指南针","binoculars":"望远镜","aid":"医疗物资 · 血包、绷带和药物","fruit":"口粮 · 苹果、梨、西梅和方便面","drink":"饮用水、可乐和雪碧 · 三种包装","shades":"墨镜","tools":"野外工具 · 折叠刀、猎刀、厨刀和多用刀","supply":"装备箱与弹药补给","power":"动力组件 · V4、V8、V12 与电机"}
func row(id:String,name:String,group:String)->Dictionary:
	return {"id":id,"name":name,"group":group,"kind":"north"}

func catalog()->Array:
	var list:=[]
	for k in db.outfits:
		list.append(row("wear_"+k,db.outfits[k][0],"穿搭"))
	for k in db.cars:
		list.append(row("auto_"+k,db.cars[k].name,"载具"))
		list.append(row("parts_"+k,db.cars[k].name+" · 分件","拆分图"))
	for p in db.sites:
		list.append(row("poi_"+p.id,p.name,"城镇与郊野"))
	for k in goods:
		list.append(row("goods_"+k,goods[k],"生存物资"))
	return list

func outfit(id:String,shades:bool=false,bag:bool=false,hat:String="")->Node3D:
	var o:Array=db.outfits[id]
	return Human.create("survivor",{"outfit":id,"shirt_tex":"cloth","shirt":Color(o[2]),"gear":Color(o[2]),"pants":Color(o[3]),"hat_kind":o[1] if hat=="" else hat,"pack":bag,"mask":id=="hazmat","shades":shades,"vest":false,"bulk":1.02,"limb":1.07,"gloves":id in ["fire","hazmat","police"]})

func model(id:String)->Node3D:
	var name:=id.get_slice("_",1)
	var n:=Node3D.new()
	if id.begins_with("wear_"):
		n.free()
		return outfit(name,name in ["police","urban"],name in ["field","blue"])
	var b:=Field.new(n)
	if id.begins_with("poi_"):
		for p in db.sites:
			if p.id==name: landmark(b,p)
	elif id.begins_with("goods_"): pickup(b,name)
	else: car(b,name,id.begins_with("parts_"))
	b.commit()
	return n

func label(b:Field,txt:String,p:Vector3,scale:float=.007):
	var l:=Label3D.new()
	var f:=SystemFont.new()
	f.font_names=["Arial","Microsoft YaHei"]
	f.font_weight=800
	l.font=f
	l.font_size=44
	l.outline_size=0
	l.text=txt
	l.modulate=Color("e7dbc1")
	l.pixel_size=scale
	l.position=p
	l.rotation.y=PI
	b.group("sign").add_child(l)

func landmark(b:Field,p:Dictionary):
	var g:String=p.id
	var wall:String=p.wall
	var sign:String=p.sign
	if g=="flats":
		b.panel_block(g,Vector3.ZERO,21,12,5,0,true)
		return
	if g=="relay":
		b.radar_dish(g,Vector3.ZERO,8,PI,1.05)
		return
	if g=="station":
		b.box(g,"paint_blue",Vector3(0,3.3,0),Vector3(8,.31,4))
		b.box(g,"concrete",Vector3(0,.06,0),Vector3(8,.12,4))
		label(b,sign,Vector3(0,3.285,-2.01),.0056)
		for x:float in [-2.66,0.,2.66]:
			b.cyl(g,"metal",Vector3(x,0,.32),.096,3.2)
			b.box(g,"paint_white",Vector3(x,1.,-.05),Vector3(.72,1.8,.55))
			b.box(g,"glass_dark",Vector3(x,1.47,-.34),Vector3(.55,.47,.04))
			b.box(g,"glow:glow_green",Vector3(x,1.5,-.365),Vector3(.32,.066,.025))
			var last:=Vector3(x+.32,1.49,-.12)
			for k in 17:
				var t:=k/16.
				var next:=Vector3(x+.32+.61*sin(t*PI),1.49-1.19*sin(t*PI)-t*.1,-.12-.32*t)
				b.beam(g,"rubber",last,next,.029,6)
				last=next
		return
	var civic:=g in ["police","hospital","base","fire","clinic"]
	var country:=g in ["sawmill","lake","farm","rail"]
	var garage:=g in ["fire","depot","rail","base"]
	var width:=15. if civic or garage else 9.8
	var deep:=8. if civic else 6.6
	var fl:=3 if g=="hospital" else 2 if civic else 1
	b.house(g,Vector3.ZERO,width,deep,3.26,{"wall":wall,"floors":fl,"roof":"gable" if country else "flat","door":"n","trim":"paint_blue" if civic else "wood_dark","enterable":true,"chimney":country,"rise":2.})
	var front:=-deep*.5
	var trim:="paint_red" if g in ["hospital","fire","market","restaurant","clinic"] else "paint_blue" if civic else "paint_green"
	b.box(g,trim,Vector3(0,2.844,front-.094),Vector3(5.2,.63,.21))
	label(b,sign,Vector3(0,2.836,front-.205))
	b.box(g,"concrete",Vector3(0,2.362,front-.62),Vector3(5.42,.144,1.54))
	for s:float in [-1.,1.]:
		b.cyl(g,"metal",Vector3(s*2.38,0,front-1.19),.065,2.33)
		if garage:
			b.box(g,trim,Vector3(4.85*s,1.49,front-.19),Vector3(4.11,2.99,.26))
			for k in 12:
				b.box(g,"metal_dark",Vector3(4.85*s,.23*k+.18,front-.33),Vector3(4.04,.026,.03))
			for j in 4:
				b.box(g,"glass_dark",Vector3(4.85*s-1.39+j*.92,1.97,front-.36),Vector3(.78,.47,.06))
		elif not country and not civic:
			for j in 9:
				b.box_rot(g,trim if j%2 else "paint_white",Vector3(s*(2.77+j*.24),2.31,front-.46),Vector3(.239,.062,1.03),Basis(Vector3.RIGHT,-.29))
		if g in ["hospital","clinic"]:
			for d in [Vector3(1.06,.34,.14),Vector3(.34,1.06,.14)]:
				b.box(g,"paint_red",Vector3(s*3.81,2.66,front-.17),d)
	if g=="fire":
		b.box(g,"brick",Vector3(8.62,5.5,1.4),Vector3(3.4,11,3.4))
		b.box(g,"glass_dark",Vector3(8.62,11.42,1.4),Vector3(3.24,.85,3.24))
		b.box(g,"paint_red",Vector3(8.62,11.94,1.4),Vector3(3.77,.18,3.77))
	if g=="base":
		b.radio_tower(g,Vector3(8.7,0,2.5))
		b.sandbags(g,Vector3(-7,0,-6),Vector3(-1,0,-6))
	if g=="lake": b.porch(g,Vector3(0,0,front-2),3,4)
	if g=="farm": b.greenhouse(g,Vector3(7.,0,1.))
	if g=="sawmill": b.woodpile(g,Vector3(3.7,0,-5.25))
	if g=="rail": b.crate_prop(g,Vector3(0,0,-6),.27)

func car(b:Field,id:String,exploded:bool):
	var spec:Dictionary=db.cars[id]
	var w:float=spec.width
	var l:float=spec.length
	var h:float=spec.height
	var paint:String=spec.paint
	var freight:=id in ["truck","rv"]
	var tall:=h>2.
	var bus:=id=="bus"
	var g:="frame"
	var ax:=l*.325
	var waist:=h*.56 if h<2. else 1.26
	var rad:=.50 if tall else .45 if id=="utility" else .344
	var glass_h:=h-waist-.077
	var cab_z:=-.30*l if freight else .04*l
	var cab_d:=l*(.264 if freight else .95 if bus else .61 if id=="utility" else .51)
	var cab_top:=w*(.93 if tall else .69 if id=="coupe" else .85 if id=="utility" else .76)
	var slope:=.085 if tall or id=="utility" else .42 if id=="coupe" else .29
	b.box(g,"metal_dark",Vector3(0,rad+.022,0),Vector3(w*.89,.2,l*.94))
	b.box(g,paint,Vector3(0,waist*.48,0),Vector3(w,.12*waist,l*.992))
	for end:float in [-1.,1.]:
		var span:=maxf(.17,l*.5-cab_d*.5-end*cab_z)
		b.box(g,paint,Vector3(0,waist*.745,end*(l*.5-span*.5)),Vector3(w,.41*waist,span))
		if id=="coupe":
			for side:float in [-1.,1.]:
				b.sculpt(g,paint,Field.T(Vector3(side*w*.394,waist*.80,end*l*.336)),ArtKit.blob_mesh(Vector3(.24,.217,.646),6,12))
	b.box(g,"rubber",Vector3(0,waist*.973,cab_z),Vector3(w*.96,.045,cab_d))
	if id=="coupe":
		for j in 5:
			b.box(g,"rubber",Vector3(0,h*.86-.03*j,l*.191+.063*j),Vector3(.87,.045,.03))
	b.sculpt(g,"glass_dark",Field.T(Vector3(0,waist,cab_z)),ArtKit.frustum_mesh(Vector2(w*.952,cab_d),Vector2(cab_top,cab_d-2*slope),glass_h))
	if id in ["coupe","ev"]:
		b.sculpt(g,paint,Transform3D(Basis(Vector3.RIGHT,PI/2.),Vector3(0,h-.068,cab_z)),ArtKit.loft_mesh([
			Vector4(cab_top*.48,.043,-cab_d*.5+slope-.042,.012),
			Vector4(cab_top*.528,.081,-.21,0),Vector4(cab_top*.518,.092,.26,.007),
			Vector4(cab_top*.494,.054,cab_d*.5-slope+.04,.022)],12))
	else:
		b.box(g,paint,Vector3(0,h-.045,cab_z),Vector3(cab_top+.064,.091,cab_d-2*slope+.04))
	if id=="utility":
		b.beam(g,"rubber",Vector3(0,waist*.95,l*.5),Vector3(0,waist*.95,l*.5+.248),.414,14)
		b.beam(g,paint,Vector3(0,waist*.95,l*.5+.235),Vector3(0,waist*.95,l*.5+.267),.236,10)
		for j in 6:b.box(g,"metal_dark",Vector3(0,h+.089,-.95+j*.465),Vector3(1.72,.049,.072))
		for s:float in [-1.,1.]:
			b.box(g,"rubber",Vector3(.814*s,h+.052,.22),Vector3(.057,.129,2.57))
			b.box(g,"metal_dark",Vector3(s*.916,.46,0),Vector3(.44,.11,2.04))
			b.beam(g,"metal_dark",Vector3(.608*s,.51,-l*.524),Vector3(.608*s,1.127,-l*.524),.044,7)
		b.beam(g,"metal_dark",Vector3(-1.02,1.1,-l*.525),Vector3(1.02,1.1,-l*.525),.051,7)
	if id=="ev":
		b.box(g,"glass_dark",Vector3(0,waist*.856,-.5*l),Vector3(w*.94,.139,.051))
		b.box(g,"#ccd0ca",Vector3(0,waist*.877,-.51*l),Vector3(w*.87,.029,.03))
	if id=="muscle":
		b.box(g,"rubber",Vector3(0,waist*.78,-.503*l),Vector3(w*.96,.214,.058))
		for s:float in [-1.,1.]:
			b.box("hood","rubber",Vector3(.208*s,waist+.061,-.358*l),Vector3(.225,.012,1.206))
			b.box(g,"rubber",Vector3(.208*s,h+.005,cab_z),Vector3(.225,.012,cab_d-2*slope))
			b.box(g,"metal_dark",Vector3(.637*s,waist+.112,l*.437),Vector3(.053,.195,.134))
	for s:float in [-1.,1.]:
		for f:float in [-1.,1.]:
			var center:=Vector3(s*w*.511,rad,ax*f)
			for k in 10:
				var a:=PI*k/10.
				var u:=Vector3(0,sin(a),cos(a))
				var v:=Vector3(0,sin(a+PI*.1),cos(a+PI*.1))
				b.beam(g,paint if id=="coupe" else "rubber",center+u*(rad+.039),center+v*(rad+.039),.052,6)
	b.box(g,"paint_white",Vector3(0,waist*.559,-l*.516),Vector3(.382,.095,.034))
	b.box(g,"paint_white",Vector3(0,waist*.668,l*.517),Vector3(.382,.095,.034))
	if freight:
		b.box(g,"tarp" if id=="truck" else "paint_white",Vector3(0,(waist+h)*.5,.165*l),Vector3(w,h-waist,l*.646))
		for j in 7:
			b.box(g,"wood_dark" if id=="truck" else "metal",Vector3(0,(waist+h)*.5,-l*.13+j*l*.095),Vector3(w+.045,h-waist+.044,.047))
	if id=="muscle":
		b.box(g,"rubber",Vector3(0,waist+.047,-l*.355),Vector3(.63,.17,.48))
		b.box(g,"paint_green",Vector3(0,waist+.19,l*.439),Vector3(w*.92,.05,.27))
	if id=="coupe":
		b.sculpt(g,paint,Field.T(Vector3(0,h*.824,.179*l)),ArtKit.blob_mesh(Vector3(w*.412,.245,.93)))
	if bus: b.box(g,"paint_red",Vector3(0,.838,0),Vector3(w+.042,.178,l+.018))
	for s:float in [-1.,1.]:
		for k in range(10 if bus else 3):
			var t:=float(k)/(9 if bus else 2)-.5
			b.beam(g,paint,Vector3(s*w*.477,waist,cab_z+t*cab_d),Vector3(s*cab_top*.5,h-.07,cab_z+t*(cab_d-2*slope)),.061 if tall else .04,5)
		if id=="rv":
			for k in 3:b.box(g,"glass_dark",Vector3(s*(w*.5+.021),h*.71,(-.027+.208*k)*l),Vector3(.063,.56,l*.151))
		b.box(g,"metal_dark",Vector3(s*(w*.5+.097),waist+.14,cab_z-cab_d*.402),Vector3(.24,.14,.135))
		b.box(g,"paint_red",Vector3(s*w*.363,waist*.84,l*.5),Vector3(.37,.13,.052))
		if id in ["coupe","utility","truck"]:
			b.beam(g,"#cdc6a1",Vector3(s*w*.36,waist*.867,-l*.48),Vector3(s*w*.36,waist*.867,-l*.511),.151 if id=="coupe" else .127,12)
			if id=="coupe":
				b.beam(g,"metal_dark",Vector3(s*w*.36,waist*.867,-l*.48),Vector3(s*w*.36,waist*.867,-l*.509),.174,12)
				b.box(g,"#b56731",Vector3(s*w*.362,waist*.547,-l*.517),Vector3(.245,.05,.046))
		else: b.box(g,"#cfceb8",Vector3(s*w*.362,waist*.847,-l*.499),Vector3(w*.212,.141,.072))
		for f:float in [-1.,1.]:
			var suffix:=("left" if s<0 else "right")+("_front" if f<0 else "_rear")
			var door:="door_"+suffix
			var wheel:="wheel_"+suffix
			var z:=cab_z+f*cab_d*.237
			b.box(door,paint,Vector3(s*w*.51,waist*.734,z),Vector3(.051,waist*.516,cab_d*.451))
			b.box(door,"metal_dark",Vector3(s*(w*.51+.03),waist*.847,z+cab_d*.119),Vector3(.069,.046,.182))
			var o:=Vector3(s*w*.49,rad,ax*f)
			b.beam(wheel,"rubber",o-Vector3.RIGHT*.16,o+Vector3.RIGHT*.16,rad,16)
			b.beam(wheel,"metal",o-Vector3.RIGHT*.17,o+Vector3.RIGHT*.17,rad*.62,12)
			b.beam(wheel,"metal_dark",o-Vector3.RIGHT*.18,o+Vector3.RIGHT*.18,rad*.31,8)
			for k in 6:
				var lug:=o+Vector3(.184*s,cos(k*TAU/6)*rad*.425,sin(k*TAU/6)*rad*.425)
				b.beam(wheel,"rubber",lug,lug+Vector3(.02*s,0,0),rad*.076,7)
			if exploded:
				b.group(door).position=Vector3(s*w*.76,waist*.75,f*.26)
				b.group(wheel).position=Vector3(s*w*.46,0,.49*f)
	for f:float in [-1.,1.]:
		b.box(g,"metal_dark",Vector3(0,waist*.51,l*f*.499),Vector3(w*1.015,.139,.12))
		var lid:="hood" if f<0 else "hatch"
		var d:=maxf(.21,l*.5-cab_d*.5-f*cab_z)
		b.box(lid,paint,Vector3(0,waist+.016,f*(l*.5-d*.5)),Vector3(w*.93,.082,d))
		if exploded:b.group(lid).position=Vector3(-.69,h*.62,f*.75)
	if spec.engine!="电机":
		if id in ["coupe","muscle"]:
			for k in 3:
				b.box("radiator","rubber",Vector3(0,waist*.663+k*.043,-l*.508),Vector3(.881,.031,.062))
		else:
			for k in 11:
				b.box("radiator","rubber",Vector3(-.42+k*.084,waist*.77,-l*.506),Vector3(.051,waist*.38,.057))
		b.box("tank","paint_white",Vector3(.55,waist*.7,-.34*l),Vector3(.24,.28,.28))
		b.cyl("tank","paint_red",Vector3(.55,waist*.7+.14,-.34*l),.061,.042)
		b.cyl("plug","metal",Vector3(.34,waist*.72,-.34*l),.036,.114)
		b.cyl("plug","tile",Vector3(.34,waist*.72+.113,-.34*l),.029,.106)
		if exploded:
			b.group("radiator").position.z=-1.12
			b.group("tank").position=Vector3(1.17,1.02,-l*.31)
			b.group("plug").position=Vector3(.86,1.25,-l*.36)
	else:
		b.box("battery","paint_blue",Vector3(0,waist*.42,0),Vector3(1.28,.18,1.57))
		if exploded:b.group("battery").position=Vector3(-2.12,.1,0)
	motor(b,"motor",spec.engine,Vector3(0,waist*.533,-l*.335))
	if exploded:b.group("motor").position=Vector3(0,h*1.03,-l*.18)
	b.group("frame").set_meta("vehicle",id)

func motor(b:Field,g:String,kind:String,c:Vector3):
	b.box(g,"metal_dark",c,Vector3(.54,.32,.47))
	var n:=int(kind.substr(1)) if kind!="电机" else 0
	if n==0:
		b.beam(g,"paint_blue",c-Vector3.RIGHT*.32,c+Vector3.RIGHT*.32,.21,12)
	for j in n:
		b.cyl(g,"metal",c+Vector3(.165*(1 if j%2 else -1),.113,-.207+floorf(j/2.)*.8/n),.056,.14,8)
	b.box(g,"paint_red" if n else "metal",c+Vector3.UP*.21,Vector3(.18,.13,.53))

func pickup(b:Field,id:String):
	var g:="supply"
	match id:
		"glow":
			b.cyl(g,"glow:glow_green",Vector3(0,.02,0),.012,.19,9)
			b.cyl(g,"paint_green",Vector3.ZERO,.014,.021)
			b.cyl(g,"paint_green",Vector3(0,.208,0),.014,.02)
			b.beam(g,"paint_green",Vector3(0,.222,0),Vector3(.021,.238,0),.005)
		"flask":
			b.sculpt(g,"soviet_green",Field.T(Vector3(0,.115,0)),ArtKit.blob_mesh(Vector3(.083,.115,.057),6,9))
			b.cyl(g,"metal",Vector3(0,.206,0),.023,.03)
			b.cyl(g,"rubber",Vector3(0,.234,0),.029,.023)
			b.box(g,"khaki",Vector3(0,.106,0),Vector3(.164,.078,.115))
		"compass":
			b.cyl(g,"metal_dark",Vector3.ZERO,.074,.022,16)
			b.cyl(g,"khaki",Vector3.UP*.022,.063,.005,24)
			for i in 32:
				var d:=Vector3(cos(i*TAU/32),0,sin(i*TAU/32))
				b.beam(g,"rubber",d*(.042 if i%4==0 else .052)+Vector3.UP*.028,d*.06+Vector3.UP*.028,.0014)
			for s:float in [-1.,1.]:
				b.beam(g,"paint_red" if s>0 else "tile",Vector3.UP*.031,Vector3(.021*s,.032,-.052*s),.009,4,0.)
		"binoculars":
			b.box(g,"metal_dark",Vector3(0,.058,0),Vector3(.149,.05,.095))
			for s:float in [-1.,1.]:
				var p:=Vector3(s*.065,.061,0)
				b.beam(g,"paint_green",p+Vector3.BACK*.084,p+Vector3.FORWARD*.114,.027,10,.062)
				b.beam(g,"rubber",p+Vector3.FORWARD*.096,p+Vector3.FORWARD*.129,.064,10)
				b.beam(g,"glass_dark",p+Vector3.FORWARD*.128,p+Vector3.FORWARD*.131,.052,12)
				b.beam(g,"rubber",p+Vector3.BACK*.082,p+Vector3.BACK*.122,.028,10)
		"shades":
			b.box(g,"metal_dark",Vector3(0,.033,0),Vector3(.156,.009,.007))
			for s:float in [-1.,1.]:
				b.sculpt(g,"glass_dark",Field.T(Vector3(.04*s,.028,0)),ArtKit.blob_mesh(Vector3(.039,.026,.009),5,9))
				b.beam(g,"rubber",Vector3(.077*s,.033,0),Vector3(.075*s,.027,.13),.004)
		"aid":
			b.box(g,"#80342c",Vector3(-.112,.036,0),Vector3(.122,.058,.206))
			b.box(g,"paint_white",Vector3(-.112,.068,0),Vector3(.09,.01,.091))
			b.box(g,"#893225",Vector3(-.112,.074,0),Vector3(.042,.003,.018))
			b.cyl(g,"tile",Vector3(-.112,.027,.103),.012,.029)
			b.cyl(g,"cloth",Vector3(0,0,.025),.046,.093,12)
			b.cyl(g,"wood_dark",Vector3(0,.093,.025),.022,.003,12)
			for j in 3:
				var p:=Vector3(.09,0,.09-.09*j)
				b.cyl(g,"rust",p,.032,.106)
				b.cyl(g,"paint_white",p+Vector3.UP*.023,.033,.062)
				b.cyl(g,["paint_red","paint_blue","soviet_green"][j],p+Vector3.UP*.102,.034,.022)
		"drink":
			for i in 3:
				for j in 3:
					var p:=Vector3(i*.144-.144,0,.16-j*.16)
					var m:String=["paint_blue","paint_red","paint_green"][i]
					var h:=.125+j*.042
					b.cyl(g,["metal","paint_white","paint_green"][j],p,.047,h,12)
					b.cyl(g,m,p+Vector3.UP*.025,.048,.088)
					b.cyl(g,"tile",p+Vector3.UP*.07,.0485,.016)
					if j:
						b.cyl(g,m,p+Vector3.UP*h,.047,.043,12,.016)
						b.cyl(g,"paint_green" if j==2 else "paint_white",p+Vector3.UP*(h+.043),.016,.031*j)
						b.cyl(g,m,p+Vector3.UP*(h+.042+.031*j),.019,.016)
		"fruit":
			for i in 3:
				var p:=Vector3(-.185+.109*i,.05,0)
				b.sculpt(g,["#a8432c","#889143","#603258"][i],Field.T(p),ArtKit.blob_mesh(Vector3(.048,.05,.047)))
				if i==1:b.cyl(g,"#889143",p+Vector3.UP*.018,.043,.068,9,.015)
				b.beam(g,"wood_dark",p+Vector3.UP*.039,p+Vector3(.01,.107 if i==1 else .07,0),.004)
			b.box(g,"paint_red",Vector3(.148,.047,0),Vector3(.137,.091,.17))
			b.box(g,"khaki",Vector3(.148,.094,0),Vector3(.114,.009,.109))
			for s:float in [-1.,1.]:b.box(g,"road_line",Vector3(.148,.052,s*.092),Vector3(.137,.029,.021))
		"tools":
			for i in 4:
				var p:=Vector3(.085*i-.12,.017,0)
				b.box(g,"wood_dark" if i%2 else "paint_green",p+Vector3.BACK*.097,Vector3(.038,.033,.15))
				b.box(g,"metal",p-Vector3.BACK*(.036+i*.024),Vector3(.028+i*.009,.012,.129+i*.046))
				b.box(g,"rust",p+Vector3.BACK*.033,Vector3(.061,.045,.012))
		"power":
			for i in 4:motor(b,g,["V4","V8","V12","电机"][i],Vector3(.78*(i-1.5),.18,0))
		"supply":
			for i in 4:
				var a:=Vector3(i*.33-.49,.113,0)
				b.box(g,["khaki","paint_green","metal","wood_old"][i],a,Vector3(.29,.22,.52))
				for s:float in [-1.,1.]:b.box(g,"metal_dark",a+Vector3(0,0,.191*s),Vector3(.298,.228,.036))
				b.box(g,"cloth",a+Vector3.UP*.113,Vector3(.16,.009,.126))

