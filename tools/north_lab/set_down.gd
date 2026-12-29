extends RefCounted
const Poses=preload("res://placed_items.gd")
const Sea=preload("res://sea_crossing.gd")
var placed=Poses.new()
var space=preload("res://surface_space.gd").new()
var guide=preload("res://place_guide.gd").new()
var item=""
var angle=0
var reason=""
var health=0

func can_start(g):
	if g.inspection or g.frozen or g.play.atlas or g.studio_active() or g.leaving:return false
	if g.motor.seat>=0 or g.rest_seat.sitting or g.region.port.freight.carrying:return false
	if g.lock or g.guns.mode or g.portrait or Sea.swimming(g) or g.jumped:return false
	return g.owns(g.active) and (not g.slots[g.active] in g.kit.WORN or g.slots[g.active] in ["back1","back2"])

func begin(g):
	if item or not can_start(g):
		if g.motor.seat>=0:g.notify("车内物品请按 Tab 存放")
		elif not g.owns(g.active):g.notify("先把要摆放的物品拿在手里")
		else:g.notify("先结束当前动作再摆放")
		return false
	g.play.clear()
	g.guns.stop()
	g.street.reset_view()
	item=g.active
	health=g.hp
	angle=posmod(roundi(rad_to_deg(g.yaw)/15.)*15,360)
	space.prepare(g,item)
	guide.build(g,item,space)
	g.note_time=0.
	update(g)
	return true

func pending():
	return item!=""

func cancel():
	if not item:return
	guide.clear()
	space.prop_list.clear()
	space.local_items.clear()
	item="";reason=""

func update(g):
	if not item:return
	if g.active!=item or not can_start(g) or g.hp<health:
		cancel()
		if g.hp>0:g.notify("摆放中断，物品留在原处")
		return
	reason=space.probe(g,item,wrapf(deg_to_rad(angle),-PI,PI))
	guide.review(g,item,space,reason,angle)

func confirm(g):
	# Re-sample for the actual click, including live occupancy and support.
	update(g)
	if not item or reason:return false
	var id=item
	var at=space.pivot
	placed.attach(g,id,wrapf(deg_to_rad(angle),-PI,PI),space.guide.basis.y)
	cancel()
	g.street.release(id,at,space.hit_point)
	return true

func intercept(g,e):
	var key=e is InputEventKey and e.pressed and not e.echo
	if not item:
		if key and e.keycode==KEY_P and not g.frozen and not g.inspection and not g.play.atlas:
			begin(g)
			return true
		return false
	if e is InputEventMouseMotion:return false
	if e is InputEventMouseButton:
		if e.pressed:
			match e.button_index:
				MOUSE_BUTTON_LEFT:confirm(g)
				MOUSE_BUTTON_RIGHT:cancel()
				MOUSE_BUTTON_MIDDLE:return false
				MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN:
					angle=posmod(angle+(15 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -15),360)
					update(g)
		return true
	if key:
		match e.keycode:
			KEY_ESCAPE,KEY_P:
				cancel()
				return true
			KEY_C,KEY_X,KEY_H,KEY_V,KEY_F11:return false
			KEY_M,KEY_TAB,KEY_F5,KEY_F9:
				cancel()
				return false
	# Keep movement and look, but never let an adjustment also swing a
	# weapon, trigger reload, operate a door or consume the held item.
	return e is InputEventKey
