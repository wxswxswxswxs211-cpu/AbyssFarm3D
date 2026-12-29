extends RefCounted
# Static hardware for both game menus and the in-world instrument overlays.
const Pixel=preload("res://pixel.gd")
const STEEL=0
const BLACKENED=1
const SILVER=2
const PAPER=Color("f1f0eb")
const LIGHT=Color("c6cace")
const FAINT=Color("93979f")
const RUST=Color("835547")
const INK=Color("101317")
const SHADOW=Color("06070ad9")
const GLINT=Color("ebecea58")
const LINE=Color("cdd0d538")
const NAME="res://finishes/north_hardware.png"
static var plate:Texture2D

static func get_plate():
	if not plate:
		var im=Image.new()
		im.load_png_from_buffer(FileAccess.get_file_as_bytes(NAME))
		plate=ImageTexture.create_from_image(im)
	return plate

static func fill(c,box,k=STEEL,tone=Color.WHITE):
	# Use intact, cropped areas for internal buttons. A single worn
	# chassis edge should not repeat across rows and slider faces.
	var u=Rect2(0,k*256.,768.,256.)
	if box.size.y<185. or box.size.x<230.:
		var start=posmod(int(box.position.x*7.+box.position.y*3.+box.size.x),121)
		# A one-pixel grain stays one pixel high even on a short row.
		var h=clampf(box.size.y,12.,184.)
		u=Rect2(36.+start,k*256.+26.+posmod(start,186-int(h)),570.,h)
	elif k==BLACKENED:u=u.grow(-19.)
	var base=[Color("292e34"),Color("101317"),Color("d2d4d3")][k]
	var mixin=[Color("c1c9d159"),Color("a3acb461"),Color("f2f4f469")][k]
	c.draw_rect(box,base*tone)
	c.draw_texture_rect_region(get_plate(),box,u,mixin*tone)
	if k==SILVER:
		line(c,box.position.x,box.position.y,box.size.x,Color("fafbfc50"))
		line(c,box.position.x,box.end.y-2,box.size.x,Color("11141e20"),2.)

static func line(c,x,y,width,col,height=1.):
	c.draw_rect(Rect2(x,y,width,height),col)

static func bevel(c,box,raised=true,col=GLINT,edge=SHADOW):
	var a=col if raised else edge
	var b=edge if raised else col
	var x=box.position.x
	var y=box.position.y
	var w=box.size.x
	var h=box.size.y
	line(c,x,y,w-1,a)
	line(c,x,y+1,1.,a,h-2)
	line(c,x+1,y+h-1,w-1,b)
	line(c,x+w-1,y,1.,b,h-1)

static func panel(c,box,k=STEEL,raised=true,tone=Color.WHITE):
	fill(c,box,k,tone)
	if k==SILVER:
		line(c,box.position.x,box.position.y,box.size.x,Color("ffffff6f"))
		line(c,box.position.x,box.end.y-1,box.size.x,Color("15192088"))
	else:
		line(c,box.position.x,box.position.y,box.size.x,LINE if raised else SHADOW)
		line(c,box.position.x,box.end.y-1,box.size.x,SHADOW if raised else Color("bbc0cc25"))

static func bolt(c,at,dir=1.):
	c.draw_circle(at+Vector2.DOWN,3.7,Color("a2a4aa77"))
	c.draw_circle(at,3.7,Color("06090c"))
	c.draw_circle(at,2.9,Color("676b6e"))
	var axis=Vector2(2,1*dir)
	c.draw_line(at-axis,at+axis,Color("202127"),1.3,true)

static func chassis(c,box,margin=13):
	c.draw_rect(box.grow(2.),Color("06070bc9"))
	fill(c,box,BLACKENED)
	fill(c,Rect2(box.position.x,box.position.y,box.size.x,6),STEEL)
	line(c,box.position.x,box.position.y,box.size.x,Color("e6e9ef91"))
	line(c,box.position.x,box.end.y-3,box.size.x,Color("aeb3b442"))
	# Local spots at the hem. Keep type and the grip edge clean.
	var pit=box.position+Vector2(37,2)
	for i in 10:
		line(c,pit.x+posmod(i*11,29),pit.y+i%3,posmod(i*7,9)+1,Color("904c3872"),1)
	var corners=box.grow(-margin)
	for x in [corners.position.x,corners.end.x]:
		for y in [corners.position.y,corners.end.y]:bolt(c,Vector2(x,y),-1. if x==corners.end.x else 1.)

static func vent(c,at,count=6,slit=7):
	for i in count:
		var x=at.x+i*6
		line(c,x,at.y,3,Color("a3a5aa9b"),slit+1)
		line(c,x,at.y,3,Color("08090cc9"),slit)

static func text(c,word,x,y,px=24,col=PAPER,w=-1,alignment=HORIZONTAL_ALIGNMENT_LEFT):
	Pixel.print_line(c,word,Vector2(x,y),px,col,w,alignment)

static func center(c,word,box,px=24,col=PAPER):
	text(c,word,box.position.x,roundi(box.get_center().y+Pixel.size_for(px)*.37),px,col,box.size.x,HORIZONTAL_ALIGNMENT_CENTER)

static func arrow(c,point,side,col=PAPER,size=8):
	var d=Vector2(side*size,0)
	var v=Vector2(0,size)
	c.draw_colored_polygon(PackedVector2Array([point-d*.5-v,point+d*.5,point-d*.5+v]),col)

static func button(c,box,caption,active=false,px=24):
	if active:panel(c,box,SILVER)
	else:
		c.draw_rect(box,Color("1c2126d5"))
		line(c,box.position.x,box.position.y,box.size.x,LINE)
	center(c,caption,box,px,INK if active else PAPER)

static func control_plate(parent,box,k=STEEL,raised=true):
	var n=Control.new()
	n.mouse_filter=Control.MOUSE_FILTER_IGNORE
	n.position=box.position
	n.size=box.size
	parent.add_child(n)
	n.draw.connect(func():panel(n,Rect2(Vector2.ZERO,n.size),k,raised))
	return n

# A narrow, hand-drawn stencil shared between the title, wardrobe, loading
# card and pause overlay. Coordinates here are on a 300 x 64 sign.
static var logotype:Texture2D
static func mark(c,p,w=300.):
	if not logotype:
		var glyphs=[
			"M0 0H42V10H27V64H15V10H0Z",
			"M52 0H64V64H52Z",
			"M84 0H115V10H89L87 12V23L115 37V55L106 64H75V54H101L103 52V43L75 29V9Z",
			"M127 0H139V26H155V0H167V64H155V37H139V64H127Z",
			"M181 0H193V64H181Z",
			"M207 0H218L237 39V0H248V64H237L218 25V64H207Z",
			"M256 64L270 0H286L300 64H288L285 49H275L277 39H283L278 11L267 64Z"
		]
		var logo='<svg xmlns="http://www.w3.org/2000/svg" width="300" height="64"><path fill="#fff" d="%s"/></svg>'%" ".join(glyphs)
		var im=Image.new()
		var err=im.load_svg_from_string(logo,2.)
		assert(err==OK)
		logotype=ImageTexture.create_from_image(im)
	var r=Rect2(p,Vector2(w,roundf(64.*w/300.)))
	c.draw_texture_rect(logotype,Rect2(p+Vector2.DOWN*2,r.size),false,SHADOW)
	c.draw_texture_rect(logotype,r,false,PAPER)

static func rail(c,box,chosen=false,light=false):
	if chosen:
		fill(c,box,SILVER)
		line(c,box.position.x,box.position.y,box.size.x,Color("ffffff73"))
	elif light:
		c.draw_rect(box,Color("b6bec21d"))
	else:
		c.draw_rect(box,Color("10151b58"))
	if not chosen:line(c,box.position.x,box.end.y-1,box.size.x,Color("d6d9dd32"))

static func shortcut(c,key,rect,selected=false):
	var col=Color("22272d") if selected else Color("e6e7e5")
	c.draw_rect(rect,Color("2e333809") if selected else Color("afb4ba10"))
	c.draw_rect(rect,Color(col,.45),false,1.)
	center(c,key,rect,12,col)

static func notch(c,x,y,col):
	c.draw_line(Vector2(x,y),Vector2(x+12,y-12),col,2.,true)
	c.draw_line(Vector2(x+6,y),Vector2(x+18,y-12),Color(col,.5),2.,true)

static func folio(c,box,paper):
	c.draw_rect(Rect2(box.position+Vector2(8,10),box.size),Color("0b0d11ac"))
	chassis(c,box.grow(9.),5)
	c.draw_rect(box,paper)

# Use only on the physical sheet. A small change in value on either side
# of the fold keeps tiny street names readable.
static func fold(c,box):
	for i in [1,2]:
		var x=roundi(box.position.x+box.size.x*i/3.)
		line(c,x-2,box.position.y,2,Color("272a3020"),box.size.y)
		line(c,x,box.position.y,2,Color("f8f4e835"),box.size.y)
	line(c,box.position.x,box.get_center().y,box.size.x,Color("181a1f17"),2)
	line(c,box.position.x,box.get_center().y+2,box.size.x,Color("f8f6ed20"))

static func tab_icon(c,i,at,col):
	c.draw_set_transform(at)
	if i==0:
		c.draw_colored_polygon(PackedVector2Array([Vector2(-10,-4),Vector2(-6,-4),Vector2(0,-9),Vector2(0,9),Vector2(-6,4),Vector2(-10,4)]),col)
		for r in [5,10]:c.draw_arc(Vector2.ZERO,r,-.89,.89,12,col,1.8,true)
	elif i==1:
		c.draw_rect(Rect2(-12,-9,24,15),col,false,2)
		line(c,-1,6,2,col,4)
		line(c,-7,9,14,col,2)
	else:
		c.draw_arc(Vector2(0,-4),7,-PI,0.,20,col,2,true)
		c.draw_arc(Vector2(0,4),7,0.,PI,20,col,2,true)
		for d in [-7,7]:line(c,d-1,-4,2,col,8)
		line(c,-6,-2,12,col,2)
		line(c,-1,-11,2,col,10)
	c.draw_set_transform(Vector2.ZERO)

static func track(c,x,y,length,ratio,hot=true):
	var k=roundi(length*clampf(ratio,0.,1.))
	line(c,x,y-2,length,Color("090b0e"),5)
	line(c,x,y-1,length,Color("50545a"),3)
	line(c,x,y-1,k,PAPER if hot else LIGHT,3)
	for n in 11:line(c,x+roundi(length*.1*n),y+6,1,FAINT if n%5==0 else LINE,4 if n%5==0 else 2)
	c.draw_rect(Rect2(x+k-5,y-11,10,22),INK)
	c.draw_rect(Rect2(x+k-4,y-10,8,19),PAPER if hot else LIGHT)
	line(c,x+k,y-6,1,Color("43474c"),11)
