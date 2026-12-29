extends Control
# A stencil cut into two passes. The empty part has a charcoal lining;
# the bright part rises inside the very same contour. No background tile.
const Steel=preload("res://north_steel.gd")
const PAPER=Color("f5f4ed")
const WARNING=Color("ed9388")
const COLD=Color("aecdea")
const EMPTY=Color("111519bf")
const SHADE=Color("070a0eca")
const SIGNS=[
	"M16 28C11 24 3 18 3 11C3 3 12 2 16 9C20 2 29 3 29 11C29 18 21 24 16 28Z",
	"M19 2L6 18H14L12 30L26 13H18Z",
	"M16 2C13 10 6 15 6 20A10 10 0 0 0 26 20C26 15 19 10 16 2Z",
	"M16 10C12 7 4 8 4 16C4 22 9 30 13 29Q16 27 19 29C23 30 28 22 28 16C28 8 20 7 16 10ZM16 7Q17 1 24 2Q23 7 16 7Z",
	"M12 18V6A4 4 0 0 1 20 6V18A7 7 0 1 1 12 18Z"
]
const CUTS=[
	"M10 15H14V11H18V15H22V19H18V23H14V19H10Z",
	"",
	"M10 19Q9 25 16 26L16 24Q12 23 12 19Z",
	"M9 17Q9 13 13 13V11Q7 11 7 17Z",
	""
]
# Four independent bodies, including the raised knee in the sprint.
const POSES=[
	"M16 2A3 3 0 1 1 15.99 2M13 9L17 9L19 14L23 18L21 20L17 16L17 19L20 29L17 30L14 22L11 30L8 29L12 18L12 13L10 18L8 17L10 11Z",
	"M21 1A3 3 0 1 1 20.99 1M16 7L20 8L23 13L27 10L29 12L23 17L18 13L15 17L21 21L23 29L20 30L17 23L11 20L7 24L1 20L2 18L7 20L11 15L14 10L10 11L7 15L5 13L9 7Z",
	"M20 5A3 3 0 1 1 19.99 5M14 11L18 12L21 17L26 16L26 18L19 20L16 17L14 20L21 21L23 28H26V30H20L18 24L14 25L10 28H15V30H4L8 27L10 23L8 22L10 15Z",
	"M24 15A3 3 0 1 1 23.99 15M2 20L11 23L16 20L23 21L26 25L30 23L31 25L25 28L22 25L14 27L2 23Z"
]
const WORDS=["生命","体力","水分","饱腹"]
static var masks=[]
static var figures=[]
var game
var expanded=false
var values=[]
var pose=0
var seated=false
var warmth=0
var changes=[0,0,0,0]
var expires=[0,0,0,0]

static func stamp(shape,edge=false):
	var style='fill="none" stroke="#fff" stroke-width="1.8" stroke-linejoin="round"' if edge else 'fill="#fff" fill-rule="evenodd"'
	var svg='<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32" viewBox="0 0 32 32"><path d="%s" %s/></svg>'%[shape,style]
	var raster=Image.new()
	var result=raster.load_svg_from_string(svg,3.)
	assert(result==OK)
	return ImageTexture.create_from_image(raster)

func setup(g,inventory=false):
	game=g
	expanded=inventory
	name="BagCondition" if expanded else "FieldCondition"
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	position=Vector2(59,692) if expanded else Vector2(0,686)
	size=Vector2(360,50) if expanded else Vector2(1366,70)
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	if masks.is_empty():
		for i in SIGNS.size():
			masks.append([stamp(SIGNS[i]),stamp(SIGNS[i]+CUTS[i]),stamp(SIGNS[i],true)])
		for cut in POSES:figures.append(stamp(cut))
	refresh()

func refresh():
	var next=[int(game.hp),int(game.energy),int(game.hydration),int(game.food)]
	var posture=game.play.stance+1 if game.play.stance else int(game.run)
	var heat=roundi(game.kit.temperature*10.)
	var inside=game.motor.seat>=0
	var changed=next!=values or warmth!=heat or seated!=inside or posture!=pose
	if not values.is_empty():
		for i in 4:
			if next[i]!=values[i]:
				changes[i]=signi(next[i]-values[i]) if game.frames>=30 else 0
				expires[i]=game.frames+78
			elif changes[i] and game.frames>=expires[i]:
				changes[i]=0
				changed=true
	if not changed:return
	pose=posture
	warmth=heat
	seated=inside
	values=next
	queue_redraw()

func shadow(rect,tex):
	draw_texture_rect(tex,rect.grow(2.),false,SHADE)
	draw_texture_rect(tex,Rect2(rect.position+Vector2(0,2),rect.size),false,SHADE)

func sign_at(i,point,side,value,tone,indicator=0):
	var r=Rect2(point,Vector2(side,side))
	var tex=masks[i]
	shadow(r,tex[0])
	draw_texture_rect(tex[0],r,false,EMPTY)
	var f=clampf(value,0.,1.)
	if f>0.:
		var source=tex[1].get_size()
		draw_texture_rect_region(tex[1],Rect2(point.x,point.y+side*(1.-f),side,side*f),Rect2(0,source.y*(1.-f),source.x,source.y*f),tone)
	draw_texture_rect(tex[2],r,false,tone)
	if indicator!=0:
		var q=point+Vector2(side+4,side*.5)
		var arrow=PackedVector2Array([q+Vector2(-3,2*indicator),q-Vector2(0,indicator),q+Vector2(3,2*indicator)])
		draw_polyline(arrow,SHADE,4.,true)
		draw_polyline(arrow,tone,1.6,true)

func _draw():
	if values.is_empty():return
	if expanded:
		draw_rect(Rect2(Vector2.ZERO,size),Color("101317dd"))
		Steel.line(self,0,0,size.x,Steel.LINE)
		for i in 4:
			var n=values[i]
			var x=10+i*89
			var color=WARNING if n<21 else PAPER
			sign_at(i,Vector2(x,9),21,n*.01,color)
			Steel.text(self,WORDS[i],x+22,24,12,Steel.LIGHT)
			Steel.text(self,"%d"%n,x+49,24,12,color,24,HORIZONTAL_ALIGNMENT_RIGHT)
			Steel.line(self,x,35,70,Color("53575e"),3)
			Steel.line(self,x,35,roundi(70*clampf(n*.01,0.,1.)),color,3)
		return
	if not seated:
		var art=figures[pose]
		var r=Rect2(31,17,38,38)
		shadow(r,art)
		draw_texture_rect(art,r,false,PAPER)
		var bright=WARNING if values[1]<=15 else PAPER
		Steel.line(self,73,34,147,SHADE,7)
		Steel.line(self,75,36,143,Color("73777d8c"),3)
		Steel.line(self,75,36,roundi(143*clampf(values[1]*.01,0.,1.)),bright,3)
		for n in [36,72,108]:Steel.line(self,74+n,36,1,Color("111419aa"),3)
	var tint=COLD if warmth<350 else WARNING if warmth>=378 else PAPER
	sign_at(4,Vector2(1120,16),36,(warmth-330.)/60.,tint)
	for j in 3:
		var i=[3,2,0][j]
		var n=values[i]
		sign_at(i,Vector2(1175+j*55,16),36,n*.01,WARNING if n<=22 else PAPER,changes[i])
