extends Control
# Only contextual actions have a persistent prompt. Keep key names in
# individual recessed caps to separate controls from the object name.
const Steel=preload("res://north_steel.gd")
const Pixel=preload("res://pixel.gd")
const KEYS=["W/S","A/D","I","F","E","U","F4","F6","O","G","R","Y","B","Q","L","Esc","Tab","Space","WASD","空格","左键","右键"]
const LONG=["长按","按住","松开"]
var text="":
	set(s):
		if text==s:return
		text=s
		queue_redraw()

func _init():
	name="Interaction"
	position=Vector2(218.,440.)
	size=Vector2(930,68)
	mouse_filter=Control.MOUSE_FILTER_IGNORE

func _draw():
	if text.is_empty():return
	var s=text.replace("\n"," ").replace("W / S","W/S").replace("A / D","A/D")
	for prefix in LONG:
		for k in ["左键","右键","R","E","F","G"]:
			s=s.replace(prefix+k,prefix+" "+k+" ")
	while "  " in s:s=s.replace("  "," ")
	var tokens=s.split(" ",false)
	var pieces=[]
	var width=0
	var px=Pixel.TITLE if tokens.size()<=5 and s.length()<=23 else Pixel.BODY
	var height=38 if px==Pixel.TITLE else 29
	var gap=10 if px==Pixel.TITLE else 8
	var length=0
	for word in tokens:
		var button=word in KEYS
		var w=ceili(Pixel.face(px).get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x)+1
		if button:w=maxi(w+12,px+2)
		var pad=(gap+5 if button else gap) if length else 0
		pieces.append([word,button,w,pad])
		length+=pad+w
	if not length:return
	# Long vehicle hints get a second line at an action boundary.
	var rows=[[]]
	var widths=[0]
	for p in pieces:
		if widths[-1]+p[3]+p[2]>878:
			rows.append([]);widths.append(0)
		if rows[-1].is_empty():p[3]=0
		rows[-1].append(p)
		widths[-1]+=p[2]+p[3]
		width=maxi(widths[-1],widths[0])
	var top=roundi((size.y-rows.size()*height)*.5)
	var bg=Rect2(465-roundi(width*.5)-15,top,width+30,rows.size()*height)
	draw_rect(bg,Color("0a0c10b8"))
	Steel.line(self,bg.position.x,bg.end.y-1,bg.size.x,Color("dce0e242"))
	for row in rows.size():
		var x=465-roundi(widths[row]*.5)
		var y=top+height*row
		for p in rows[row]:
			x+=p[3]
			var box=Rect2(x,y,p[2],height)
			if p[1]:
				box=box.grow_individual(0,-5,0,-5)
				draw_rect(box,Steel.PAPER)
				Steel.line(self,x,box.end.y-1,p[2],Color("84888c"))
			Steel.center(self,p[0],box,px,Steel.INK if p[1] else Steel.PAPER)
			x+=p[2]
