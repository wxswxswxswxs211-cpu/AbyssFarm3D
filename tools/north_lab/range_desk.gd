extends Control
# Fixed native grid shared with the pause screen. A free cursor is used
# only in the index or help, never in either live camera.
const Steel=preload("res://north_steel.gd")
const INK=Color("181b20")
const PAPER=Color("f2f0e9")
const SMOKE=Color("b6bec3")
const SHADE=Color("0c1015cb")
const COLS=5
const ROWS=17
const START=Vector2(98,138)
const CELL=Vector2(234,30)
const BACK=Rect2(1017,594,180,52)
const EXIT=Rect2(781,594,205,52)
const LIST=Rect2(171,594,231,52)
var page=""
var over=-1
var highlight=0
var clear_view=false
var game

func bind(g):
	game=g
	var layer=CanvasLayer.new()
	g.add_child(layer)
	g.guns.line.optic.reparent(layer,false)
	layer.add_child(self)
	size=Vector2(1366,768)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR

func box(i):
	return Rect2(START+Vector2(i/ROWS,i%ROWS)*CELL,CELL-Vector2(4,1))

func hit(pt):
	if page=="list":
		for i in game.gallery.racks.key.size():
			if box(i).has_point(pt):return i
	else:
		if LIST.has_point(pt):return -2
		if EXIT.has_point(pt):return -3
		if BACK.has_point(pt):return -4
	return -1

func consume(g,e):
	var room=g.gallery
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_TAB:
				room.menu(g,"" if page=="list" else "list")
			KEY_ESCAPE:room.menu(g,"")
			KEY_F10:room.leave(g)
			KEY_F11:g.Pref.fullscreen(g)
			_:
				if page!="list":return
				var step={KEY_UP:-1,KEY_DOWN:1,KEY_LEFT:-ROWS,KEY_RIGHT:ROWS}.get(e.keycode,0)
				highlight=posmod(highlight+step,room.racks.key.size())
				if e.keycode in [KEY_ENTER,KEY_KP_ENTER]:
					var selected=highlight
					room.menu(g,"")
					room.equip(g,selected)
	elif e is InputEventMouseMotion:
		over=hit(e.position)
		if over>=0:highlight=over
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_LEFT:
			var i=hit(e.position)
			if i>=0:room.menu(g,"");room.equip(g,i)
			elif i==-2:room.menu(g,"list")
			elif i==-3:room.leave(g)
			elif i==-4:room.menu(g,"")
		elif e.button_index==MOUSE_BUTTON_RIGHT:room.menu(g,"")
	queue_redraw()

func tag(s,x,y,px=12,col=PAPER,w=-1,align=HORIZONTAL_ALIGNMENT_LEFT):
	Steel.text(self,s,x+1,y+1,px,Color("060709ae"),w,align)
	Steel.text(self,s,x,y,px,col,w,align)

func _draw():
	if not game or not game.gallery or not game.gallery.ready:return
	var m=game.gallery
	var rack=m.racks
	var f=game.guns
	if page=="list":
		draw_rect(Rect2(0,0,1366,768),Color("0608108f"))
		Steel.chassis(self,Rect2(66,42,1234,675))
		Steel.text(self,"武器清单",101,103,36)
		Steel.text(self,"北岸靶场    /    %d 件     ·     16 组枪架"%rack.key.size(),298,99,12,SMOKE)
		Steel.text(self,"单击取用     或     方向键选择   Enter 确认",718,101,12,PAPER,543,HORIZONTAL_ALIGNMENT_RIGHT)
		Steel.line(self,100,119,1165,Steel.LINE)
		for i in rack.key.size():
			var rect=box(i)
			var is_hot=i==highlight
			if is_hot:Steel.panel(self,rect,Steel.SILVER)
			elif i==m.current:draw_rect(rect,Color("5a606ac0"))
			elif i%2==0:draw_rect(rect,Color("a6b2c00a"))
			var pos=rect.position
			Steel.text(self,"%02d"%(i+1),pos.x+8,pos.y+18,12,INK if is_hot else SMOKE)
			Steel.text(self,game.WORLD[rack.key[i]][0],pos.x+42,pos.y+19,12,INK if is_hot else PAPER)
			if i==m.current:Steel.arrow(self,pos+Vector2(211,14),-1,INK if is_hot else PAPER,5)
		Steel.line(self,100,664,1165,Steel.LINE)
		var n=rack.place[highlight]
		Steel.text(self,"枪架 %02d    /    "%(n+1)+rack.RACKS[n][0],105,688,12)
		Steel.text(self,"Tab 或 Esc    收起",967,688,12,SMOKE,292,HORIZONTAL_ALIGNMENT_RIGHT)
		return
	if page=="help":
		draw_rect(Rect2(0,0,1366,768),Color("060810a6"))
		Steel.chassis(self,Rect2(117,74,1132,619))
		Steel.text(self,"北岸靶场",171,162,48)
		Steel.text(self,"当前动作已停住    /    独立练习，无需保存",767,157,12,SMOKE,430,HORIZONTAL_ALIGNMENT_RIGHT)
		Steel.line(self,172,192,1024,Steel.LINE)
		var columns=[
			[["W A S D","移动"],["Shift / Ctrl","跑步 / 慢走"],["C / X","蹲下 / 卧倒"],["1   2   3","三条靶道"],["4 / Home","回到镜前"],["退格","清空弹孔和记录"]],
			[["F / I","从架上取枪 / 检视"],["J / 鼠标侧键","近身反击"],["滚轮 / ← →","换一把"],["左键 / 右键","开火 / 瞄准"],["R / 长按 R","装填 / 卸弹"],["B","切换霰弹类型"]],
			[["V / T","切换视角 / 环绕近看"],["Y","换到另一只手"],["C / X","蹲下 / 卧倒"],["F3 / F4","换装 / 动作速度"],["P","定格 / 继续"],["F8 / F11","隐藏提示 / 全屏"]]]
		for which in 3:
			var x=175+which*353
			Steel.text(self,["位置","持枪","动作"][which],x,241,24,PAPER)
			for j in columns[which].size():
				var y=291+44*j
				Steel.text(self,columns[which][j][0],x,y,12,SMOKE)
				Steel.text(self,columns[which][j][1],x+122,y,12,PAPER)
		Steel.line(self,172,554,1024,Steel.LINE)
		Steel.button(self,LIST,"武器清单   Tab",over==-2)
		Steel.button(self,EXIT,"离开   F10",over==-3)
		Steel.button(self,BACK,"继续   Esc",over==-4)
		return
	if clear_view:return
	var ix=m.current
	var action={"bash":"反击","draw":"取枪","reload":"装填","unload":"卸弹","fire":"击发","inspect":"检视"}.get(f.mode,"")
	var block=Rect2(35,626,325,108)
	draw_rect(block,SHADE)
	Steel.line(self,35,626,325,Steel.LINE)
	Steel.line(self,35,626,3,PAPER,108)
	tag("%02d / %02d     "%[ix+1,rack.key.size()]+("左手" if game.left_hand else "右手")+"     "+["站姿","蹲姿","卧姿"][game.play.stance]+"     "+("定格" if m.paused else ["原速","0.4 ×","0.12 ×"][m.rate]),52,650,12,SMOKE)
	tag(game.WORLD[game.active][0],52,681,24)
	var state=f.supply.state(game,f.ammo,f.equipped)
	tag("余弹 %02d     "%state.rounds+f.supply.hud(game,f.ammo,f.equipped),52,713,12)
	tag(action,270,714,12,PAPER,71,HORIZONTAL_ALIGNMENT_RIGHT)
	if action:Steel.line(self,35,731,325*f.progress(),PAPER,3)
	var hint="T 返回    Shift+滚轮 升降    中键 归位" if m.closeup.enabled else "4 镜前   1-3 靶道   T 近看   Tab 武器   Esc 说明"
	draw_rect(Rect2(988,696,342,38),SHADE)
	Steel.line(self,988,696,342,Steel.LINE)
	tag(hint,995,719,12,SMOKE,326,HORIZONTAL_ALIGNMENT_CENTER)
	if game.pref.reticle and not f.ads and not m.closeup.enabled:
		var pos=Vector2(683,384)
		draw_circle(pos,3.,Color("000000b8"))
		draw_circle(pos,1.3,PAPER)
	var msg=""
	if m.focus>=0:msg="F    取用    "+game.WORLD[rack.key[m.focus]][0]
	elif game.note_time>0:msg=game.note
	elif f.clearance.blocked:msg="枪口受阻"
	if msg:
		var w=maxi(222,ceili(Steel.Pixel.face().get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,Steel.Pixel.BODY).x)+49)
		var y=441 if m.focus>=0 else 36
		draw_rect(Rect2(683-w*.5,y,w,35),SHADE)
		tag(msg,683-w*.5,y+22,12,PAPER,w,HORIZONTAL_ALIGNMENT_CENTER)
	var lane=m.hall.last_hit
	if lane<0 or Time.get_ticks_msec()-m.hall.last_at>4600:return
	var card=Rect2(1194,33,136,179)
	draw_rect(card,SHADE)
	var mid=card.position+Vector2(68,73)
	draw_rect(Rect2(mid-Vector2(47,63),Vector2(94,126)),Color("d3cfc2"))
	draw_circle(mid,20.,INK)
	for i in 5:draw_arc(mid,(i+1)*8.1,0,TAU,32,SMOKE if i<3 else INK,1.,true)
	var shots=m.hall.tallies[lane]
	for j in shots.size():
		var point=mid+shots[j]*100.
		draw_circle(point,2.9,INK)
		draw_circle(point,2.,Color("b95648") if j==shots.size()-1 else PAPER)
	tag("%02d m    /    %d"%[m.hall.LENGTHS[lane],shots.size()],1194,196,12,PAPER,136,HORIZONTAL_ALIGNMENT_CENTER)
