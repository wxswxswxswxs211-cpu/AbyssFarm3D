extends Control
const Steel=preload("res://north_steel.gd")
const Pref=preload("res://north_options.gd")
const PANEL=Rect2(235,49,896,670)
const RESTORE=Rect2(275,632,193,50)
const CANCEL=Rect2(706,632,169,50)
const APPLY=Rect2(888,632,202,50)
const START=211
const SPACE=49
const METER_X=590
const METER_W=292
var base={}
var pending={}
var game
var tab=0
var selection=0
var drag=-1
var hover=-1
var error=""

func _ready():
	hide()
	mouse_filter=Control.MOUSE_FILTER_STOP
	size=Vector2(1366,768)
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR

func open(g=null):
	game=g
	base=Pref.start(g)
	pending=base.duplicate()
	drag=-1;hover=-1;selection=0;error=""
	show()
	queue_redraw()

func dismiss(accept=false):
	drag=-1
	if accept:
		if not Pref.save(pending):
			error="写入失败。可以重试，或按 Esc 放弃更改。"
			queue_redraw()
			return
		base=pending.duplicate()
	Pref.apply(base,game)
	if game:game.ui.status()
	hide()
	game=null

func step_tab(index):
	tab=posmod(index,Pref.PAGES.size())
	selection=0
	drag=-1
	hover=-1
	error=""
	queue_redraw()

func tab_box(i):return Rect2(276+i*274,136,266,51)
func row(i):return Rect2(275,START+i*SPACE,815,45)

func update_value(n):
	var item=Pref.PAGES[tab][selection]
	var value=clampi(roundi(float(n-item[2])/item[4])*item[4]+item[2],item[2],item[3])
	if pending[item[0]]==value:return
	pending[item[0]]=value
	error=""
	# Display mode changes wait for Apply so moving the pointer cannot
	# switch resolution mid-drag. Volume and exposure are safe to preview.
	if tab==0:Pref.mix(pending)
	if item[0]=="brightness" and game:
		game.zone.env.adjustment_enabled=value!=100
		game.zone.env.adjustment_brightness=value*.01
	queue_redraw()

func adjust(direction):
	var item=Pref.PAGES[tab][selection]
	var v=pending[item[0]]
	if item[0]=="fps" or item[3]==1:
		update_value(posmod(v+direction,item[3]+1))
	else:update_value(v+direction*item[4])

func slide(x):
	var item=Pref.PAGES[tab][drag]
	selection=drag
	update_value(lerpf(item[2],item[3],clampf((x-METER_X)/float(METER_W),0.,1.)))

func reset_tab():
	for i in Pref.PAGES[tab].size():
		selection=i
		update_value(Pref.PAGES[tab][i][5])
	selection=0
	error=""
	queue_redraw()

func _draw():
	draw_rect(Rect2(0,0,1366,768),Color("07080bd1"))
	Steel.chassis(self,PANEL)
	Steel.mark(self,Vector2(277,80),139.)
	Steel.text(self,"设置",445,103,24)
	Steel.text(self,"Q   /   E      切换分页",774,102,12,Steel.LIGHT,313,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in Pref.TABS.size():
		var area=tab_box(i)
		Steel.rail(self,area,i==tab,hover==10+i)
		var ink=Steel.INK if i==tab else Steel.PAPER
		Steel.tab_icon(self,i,area.get_center().round()+Vector2(-40,0),ink)
		Steel.center(self,Pref.TABS[i],area.grow_individual(-32,0,0,0),24,ink)
	var fields=Pref.PAGES[tab]
	for i in fields.size():
		var box=row(i)
		var hot=i==selection
		var item=fields[i]
		var value=pending[item[0]]
		var slider=item[3]>5
		var cy=roundi(box.get_center().y)
		if hot:
			Steel.fill(self,box,Steel.STEEL,Color("e8e8e8"))
			Steel.line(self,box.position.x,box.position.y+3,4.,Steel.PAPER,39.)
			Steel.bevel(self,box,true,Steel.LINE)
		else:Steel.line(self,box.position.x,box.end.y,box.size.x,Steel.LINE)
		Steel.text(self,item[1],299,cy+8,24,Steel.PAPER if hot else Steel.LIGHT)
		if slider:
			var u=clampf(float(value-item[2])/float(item[3]-item[2]),0.,1.)
			Steel.track(self,METER_X,cy,METER_W,u,hot)
		for d in [-1,1]:
			var x=1056 if d>0 else (545 if slider else 841)
			Steel.arrow(self,Vector2(x,cy),d,Steel.PAPER if hot else Steel.FAINT,7)
		Steel.text(self,Pref.description(item,value),885,cy+8,24,Steel.PAPER,140,HORIZONTAL_ALIGNMENT_CENTER)
	if tab==2:
		Steel.text(self,"常用操作",299,415,12,Steel.LIGHT)
		Steel.line(self,368,411,700,Steel.LINE)
		for i in 3:
			var keys=[["H  /  V","切换视角"],["Y","切换持物手"],["Alt","自由观察"]][i]
			var x=300+262*i
			Steel.shortcut(self,keys[0],Rect2(x,451,84,43))
			Steel.text(self,keys[1],x+102,481,24,Steel.LIGHT)
	Steel.line(self,276,561,814,Steel.LINE)
	Steel.notch(self,276,589,Steel.LIGHT)
	Steel.text(self,fields[selection][6] if error.is_empty() else error,308,587,12,Steel.PAPER)
	Steel.button(self,RESTORE,"本页默认值",hover==20)
	Steel.button(self,CANCEL,"返回  Esc",hover==21)
	Steel.button(self,APPLY,"应用并返回",hover==22 or (hover<20 and pending!=base))
	Steel.text(self,"Enter  应用",533,663,12,Steel.FAINT)

func hit(p):
	for i in 3:
		if tab_box(i).has_point(p):return 10+i
	for i in Pref.PAGES[tab].size():
		if row(i).has_point(p):return i
	if RESTORE.has_point(p):return 20
	if CANCEL.has_point(p):return 21
	if APPLY.has_point(p):return 22
	return -1

func click(p):
	var k=hit(p)
	if k<0:return
	match k:
		20:reset_tab()
		21:dismiss()
		22:dismiss(true)
		10,11,12:step_tab(k-10)
		_:
			selection=k
			var item=Pref.PAGES[tab][k]
			if item[3]<=5:adjust(-1 if p.x<898 else 1)
			elif p.x>=METER_X-9 and p.x<=METER_X+METER_W+9:
				drag=k;slide(p.x)
			elif p.x>507 and p.x<METER_X:adjust(-1)
			elif p.x>=1000:adjust(1)
	queue_redraw()

func consume(e):
	if not visible:return false
	if e is InputEventKey and e.pressed:
		if drag>=0:drag=-1
		if e.echo and e.keycode not in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:return true
		match e.keycode:
			KEY_ESCAPE:dismiss()
			KEY_ENTER,KEY_KP_ENTER:dismiss(true)
			KEY_Q:step_tab(tab-1)
			KEY_E:step_tab(tab+1)
			KEY_TAB:step_tab(tab+(-1 if e.shift_pressed else 1))
			KEY_W,KEY_UP:selection=posmod(selection-1,Pref.PAGES[tab].size())
			KEY_S,KEY_DOWN:selection=posmod(selection+1,Pref.PAGES[tab].size())
			KEY_A,KEY_LEFT:adjust(-1)
			KEY_D,KEY_RIGHT,KEY_SPACE:adjust(1)
		hover=-1
		queue_redraw()
	elif e is InputEventMouseMotion:
		if drag>=0:slide(e.position.x)
		else:
			var k=hit(e.position)
			if k!=hover:
				hover=k
				if k>=0 and k<10:selection=k
				mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if k>=0 else Control.CURSOR_ARROW
				queue_redraw()
	elif e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_LEFT:
			if e.pressed:click(e.position)
			else:drag=-1
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			var k=hit(e.position)
			if k>=0 and k<10:
				selection=k
				adjust(1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -1)
	return true
