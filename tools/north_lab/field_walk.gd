extends RefCounted
# Unenforced observations for the separate, no-save coast route only.
# Layout: standing point, subject, eye offset at the subject, caption.
const STOPS=[
	[Vector2(222.,61.8),Vector2(220.,49.),1.03,"东站林缘    慢慢靠近鹿群"],
	[Vector2(373.,88.2),Vector2(370.,81.),.85,"公路牧草地    牛群"],
	[Vector2(-365.,-41.7),Vector2(-364.,-51.),.38,"西线草坡    当心野猪"],
	[Vector2(-4620.,-3809.),Vector2(-4620.,-3793.),1.34,"北坡熊洞    保持距离"],
	[Vector2(-16.21,-7.67),Vector2(-10.13,-6.6),.39,"店后    狗和野鸡"],
	[Vector2(8.74,5.24),Vector2(7.83,6.407),1.52,"果树下    松鼠和小鸟"],
	[Vector2(1.91,10.81),Vector2(0.,7.68),5.6,"站前街    电线杆上的乌鸦"],
	[Vector2(-2850.,-3874.),Vector2(-2907.,-3939.),44.,"双针瀑布    水雾落在赤岩峡的上游"],
	[Vector2(-2818.354,-3488.),Vector2(-2823.435,-3485.895),.0,"赤岩峡    石滩前的鳟鱼"],
	[Vector2(-2884.814,-2896.),Vector2(-2892.814,-2896.),.0,"松涧湖    顺着水纹看鱼"],
	[Vector2(5831.047,1295.),Vector2(5834.936,1298.889),.0,"南港以北    近岸鲱鱼群"]]
var index=-1

func advance(g):
	if not g.field_test or not g.coast_test or g.port_test or g.motor.seat>=0 or g.rest_seat.sitting or g.lock or g.frozen or g.inspection:return
	index=(index+1)%STOPS.size()
	var row=STOPS[index]
	var place=row[0]
	var subject=row[1]
	g.play.clear();g.guns.stop();g.street.reset_view()
	g.terrain.trail.clear()
	var ground=g.region
	ground.fauna.stop()
	ground.tide.stop()
	g.pawn.position=Vector3(place.x,ground.plan.height(place.x,place.y)+.04,place.y)
	ground.ensure(g)
	var y=ground.ground_at(place.x,place.y)
	g.pawn.position.y=y+.024
	g.pawn.velocity=Vector3.ZERO;g.kit.previous=g.pawn.position
	g.play.posture(0,true);g.jumped=false;g.portrait=false
	g.yaw=atan2(place.x-subject.x,place.y-subject.y)
	var surface=ground.plan.waterline(subject.x,subject.y)
	var level=maxf(surface,ground.ground_at(subject.x,subject.y))
	g.pitch=atan2(level+row[2]-g.eye().y,place.distance_to(subject))
	g.first=true;g.pawn.rotation.y=g.yaw
	g.orbit.reset();g.camera_tick(.51)
	g.kit.clock=.0
	g.zone.shift.interior=.0;g.zone.paint_sky()
	g.notify(row[3]+"    F7 观察下一处    F4 沿路走",6.4)
	g.ui.status()
