extends Control
# Current rounds have their own sized field. Availability may mean loose
# cartridges, extra magazines, or a different kind of loaded shell.
const Steel=preload("res://north_steel.gd")
var title=""
var count=-1
var stock=""

func _init():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	position=Vector2(33,653)
	size=Vector2(446,44)
	name="WeaponReadout"
	hide()

func read(s,n,extra):
	if title==s and count==n and stock==extra:return
	title=s;count=n;stock=extra
	queue_redraw()

func emboss(word,x,y,px=12,tone=Steel.PAPER,span=-1,align=HORIZONTAL_ALIGNMENT_LEFT):
	Steel.text(self,word,x+1,y+1,px,Color("030506f7"),span,align)
	Steel.text(self,word,x,y,px,tone,span,align)

func _draw():
	if count<0:return
	var tone=Color("f1a09a") if count==0 else Steel.PAPER
	var width=clampi(maxi(title.length(),stock.length())*12+92,181,440)
	for j in 32:
		var edge=roundi(width*j/32.)
		var next=roundi(width*(j+1)/32.)
		Steel.line(self,edge,0,next-edge,Color(.028,.037,.052,.60*(1.-smoothstep(.45,1.,j/32.))),43)
	emboss(str(count),0,30,24,tone,46,HORIZONTAL_ALIGNMENT_CENTER)
	Steel.line(self,49,6,1,Steel.GLINT,31)
	emboss(title,61,17)
	emboss(stock,61,34,12,Steel.LIGHT)
