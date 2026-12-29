extends RefCounted
# The equipment list includes the original seven as well as every entry
# in ArsenalBook. Copies of a weapon from different houses share one stand.
const RACKS=[
	["鹰系与手枪","eagle ns_gold ns_silver ns_1911 ns_engraved ns_fnx pistol"],
	["执勤手枪","ns_g19 ns_makarov ns_p1 ns_cz ns_mkii ns_red9 ns_pb"],
	["左轮与单发","ns_revolver ns_snub ns_derr ns_rose ns_ace ns_flare ns_longhorn"],
	["紧凑型","ns_scorpion ns_mp5 ns_mp5sd ns_ump ns_bizon"],
	["折托与短型","ns_vikhr ns_uzi ns_rak ns_aks ns_aks74"],
	["制式步枪","sling1 ns_m4glass ns_m16 ns_scarh ns_fal"],
	["弯匣步枪","ns_akm ns_akdrum ns_ak74 ns_101 ns_rpk"],
	["无托步枪","ns_famas ns_aug ns_aug3 ns_augshort ns_famas_s"],
	["精确步枪","awm barrett ns_svd ns_sv98 ns_ssg"],
	["长枪与短枪","ns_vss ns_val ns_m14 ns_ots14 ns_falfold"],
	["木托猎枪","ns_mosin ns_obrez ns_tundra ns_cr527 ns_cr550"],
	["运动步枪","ns_sporter ns_sporter_s ns_pioneer ns_lever ns_trumpet"],
	["折管步枪","ns_sks ns_bk18 ns_bk18s ns_blaze ns_blazes"],
	["单管与双管","sling2 double12 ns_bk43 ns_bk43s ns_18ga"],
	["霰弹枪","ns_pump ns_pump_s ns_vaiga ns_r12 ns_18gas"],
	["支援与猎弩","ns_m249 ns_pkm ns_cross ns_recurve"]
]
const BAY=1.62
const SIDE=5.90
const FIRST=6.876
var key=[]
var hung=[]
var walls=[]
var index={}
var boxes=[]
var place=[]
var plate_width=[]
var plate_height=[]

func build(g,h):
	for n in RACKS.size():
		var side=-1. if n<8 else 1.
		var bay=Node3D.new()
		bay.name="Rack_%02d"%(n+1)
		bay.position=Vector3(SIDE*side,0.,FIRST-BAY*(n%8))
		bay.rotation.y=-side*PI/2
		h.root.add_child(bay)
		walls.append(bay)
		h.bar(bay,Vector3(0,1.40,.043),Vector3(BAY-.012,2.76,.066),"162024","steel")
		h.bar(bay,Vector3(0,1.4,.095),Vector3(BAY-.089,2.051,.042),"e4d9cb" if n%3 else "ddcab9","laminate")
		h.bar(bay,Vector3(.0,.192,.185),Vector3(BAY-.05,.331,.262),"344245","oil")
		for x in [-.387,.387]:
			h.bar(bay,Vector3(x,.208,.327),Vector3(.741,.251,.025),"485354","enamel")
			h.bar(bay,Vector3(x,.244,.361),Vector3(.175,.021,.041),"96a0a0","zinc")
		for x in [-.768,.768]:
			h.bar(bay,Vector3(x,1.415,.176),Vector3(.054,2.754,.22),"3e4345","steel")
			h.bar(bay,Vector3(x,1.52,.295),Vector3(.013,2.546,.012),"798083","zinc")
		for y in [.376,2.458]:
			h.bar(bay,Vector3(0,y,.241),Vector3(1.54,.038,.262),"3c4545","steel")
		h.bar(bay,Vector3(0,2.602,.17),Vector3(1.499,.206,.079),"fafbff","blueplate")
		h.letters(bay,"%02d     %s"%[n+1,RACKS[n][0]],Vector3(.0,2.612,.212),.092,"e0dbca")
		h.bar(bay,Vector3(0,2.74,.273),Vector3(1.57,.076,.422),"293337","steel")
		h.bar(bay,Vector3(0,2.69,.367),Vector3(1.223,.027,.068),"ffefcc","light")
		var shell=g.zone.collide(bay,Vector3(0,1.4,.202),Vector3(BAY,2.8,.396))
		shell.set_meta("surface","metal")
		shell.set_meta("gallery_bay",n)
		var ids=RACKS[n][1].split(" ")
		for j in ids.size():
			var id=ids[j]
			var xy=Vector2(0,2.245-j*.411)
			var w=1.45
			var ht=.373
			var bow=id in ["ns_cross","ns_recurve"]
			if n<3:
				xy=Vector2((float(j%2)-.5)*.744,2.134-float(j/2)*.478)
				if j==6:xy.x=0.
				w=.654;ht=.426
			elif bow:
				xy=Vector2(-.344 if j==2 else .406,1.01)
				w=.794 if j==2 else .663
				ht=1.09
			var k=key.size()
			key.append(id);index[id]=k
			place.append(n)
			var anchor=Vector3(xy.x,xy.y,.238)
			var hook=Node3D.new()
			hook.name="Stand_"+id
			bay.add_child(hook)
			hook.position=anchor
			var shape=g.drops[id].get_child(0).duplicate()
			hook.add_child(shape)
			shape.transform=Transform3D(Basis.IDENTITY if bow else Basis(Vector3.FORWARD,Vector3.RIGHT,Vector3.DOWN),Vector3.ZERO)
			var bb=g.zone.bounds(hook)
			shape.position=-bb.get_center()
			hung.append(shape)
			plate_width.append(bb.size.x)
			plate_height.append(bb.size.y)
			boxes.append(Rect2(xy-Vector2(w,ht)*.5,Vector2(w,ht)))
			var radius=maxf(.034,bb.size.x*.265)
			for x in [-radius,radius]:
				var arm=Vector3(x,.026 if n<3 else .0 if not bow else -.125,-.075)
				h.bar(hook,arm,Vector3(.019,.022,.141),"313232","rubber")
				h.bar(hook,arm+Vector3(0,.008,.076),Vector3(.018,.038,.02),"464446","steel")
			var tag=Vector3(0,-ht*.461,-.045)
			if n>=3 and not bow:tag.x=-.48
			h.bar(hook,tag,Vector3(.49,.063,.018),"a9a797","paper")
			h.letters(hook,"%02d   "%(k+1)+g.WORLD[id][0],tag+Vector3(0,.001,.011),.039,"232427")

func aimed(g):
	var dir=-g.cam.global_basis.z
	var hit=g.cast(g.cam.position,g.cam.position+dir*6.5)
	if not hit or not hit.collider.has_meta("gallery_bay"):return -1
	if hit.position.distance_to(g.eye())>3.4:return -1
	var n=int(hit.collider.get_meta("gallery_bay"))
	var centre=walls[n].to_local(hit.position)
	var v=walls[n].global_basis.inverse()*dir
	if v.z>-.06:return -1
	var pt=centre+v*((.238-centre.z)/v.z)
	for i in key.size():
		if place[i]==n and boxes[i].has_point(Vector2(pt.x,pt.y)):return i
	return -1
