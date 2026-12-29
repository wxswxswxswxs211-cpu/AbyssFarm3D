extends Control
const Plate=preload("res://north_steel.gd")
const INK=Color("191b1e")
var face=""
var condition=""
var pips=0
var strength=0
var lamp=false
var alert=false

func _init():
	position=Vector2(38,558)
	size=Vector2(220,49)
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	hide()

func sync(g):
	var r=g.region.works.dust
	visible=not g.portrait and (r.warning or r.dose>.001)
	if not visible:return
	var id=r.worn(g)
	face="滤罐 %d%%"%ceili(r.filters[id]) if id else "未戴面罩"
	if not r.warning:face="已脱离尘区"
	elif r.sheltered:face="室内避险"
	elif r.cabin:face="车内  "+("有面罩" if id and r.filters[id]>.0 else "无防护")
	elif id and r.filters[id]<=.0:face="滤罐耗尽"
	alert=r.risk>1.1 or (r.dose>=41. and r.risk>r.CUT)
	condition="辐射 %3d%%"%ceili(r.dose)
	lamp=r.strike>.0 and r.warning
	strength=0 if r.sheltered else ceili(maxf(r.field,r.plume*.67)*5.)
	pips=ceili(r.dose*.15)
	queue_redraw()

func _draw():
	var box=Rect2(Vector2.ZERO,size)
	Plate.panel(self,box,Plate.STEEL)
	var ink=Color("efb5a1") if alert else Plate.PAPER
	var faceplate=Rect2(4,4,212,40)
	draw_rect(faceplate,INK)
	Plate.bevel(self,faceplate,false,Plate.LINE)
	var at=Vector2(25,24)
	draw_circle(at,14.,Color("ad8c72") if alert else Plate.LIGHT)
	for i in 3:
		var arc=PackedVector2Array([at])
		for n in 6:arc.append(at+Vector2.RIGHT.rotated((i*2.+n*.2)*PI/3.)*12.)
		draw_colored_polygon(arc,INK)
	draw_circle(at,4.,Color("ad8c72") if alert else Plate.LIGHT)
	draw_circle(at,2.8,INK)
	Plate.text(self,condition,46,20,12,ink)
	Plate.text(self,face,112,20,12,Plate.LIGHT,94,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 15:Plate.line(self,46+i*9,27,7,ink if i<pips else Color("42464a"),7)
	for i in 5:
		var h=3+i*2
		Plate.line(self,186+i*4,35-h,3,Plate.PAPER if i<strength and lamp else Plate.FAINT if i<strength else Color("42464a"),h)
