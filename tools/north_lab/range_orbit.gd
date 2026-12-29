extends RefCounted
# The observer orbits a pose without changing shot origin or the view rig.
# Wall checks avoid putting the camera inside a cabinet on tight turns.
const Glass=preload("res://range_mirror.gd")
var eye:Camera3D
var enabled=false
var yaw=-.91
var elevation=.088
var radius=1.69
var offset=.0

func setup(g):
	eye=Camera3D.new()
	g.add_child(eye)
	eye.near=.026;eye.far=69.
	eye.fov=33.
	eye.environment=g.cam.environment
	eye.cull_mask=Glass.BODY|Glass.HALL

func set_active(g,on):
	enabled=on
	g.guns.line.optic.modulate.a=0. if enabled else 1.
	if enabled:
		update(g)
		eye.make_current()
	else:g.cam.make_current()

func handle(g,e):
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_T:
		set_active(g,not enabled)
		if enabled:g.notify("移动鼠标转动    滚轮拉近    按住 Alt 调整瞄准    T 返回",3.7)
		return true
	if not enabled:return false
	if e is InputEventMouseMotion and not Input.is_key_pressed(KEY_ALT):
		yaw=wrapf(yaw+g.mouse_turn(e.relative.x)*1.42,-PI,PI)
		elevation=clampf(elevation-g.mouse_turn(e.relative.y,true),-.92,1.38)
		return true
	if e is InputEventMouseButton:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			if e.pressed:
				var step=1. if e.button_index==MOUSE_BUTTON_WHEEL_UP else -1.
				if e.shift_pressed:offset=clampf(offset+.07*step,-1.27,.56)
				else:radius=clampf(radius*pow(.835,step),.59,4.44)
			return true
		if e.button_index==MOUSE_BUTTON_MIDDLE:
			radius=1.69;offset=0.;yaw=-.91;elevation=.088
			return true
	if e is InputEventKey and e.keycode in [KEY_H,KEY_V,KEY_O,KEY_HOME,KEY_1,KEY_2,KEY_3,KEY_4]:
		set_active(g,false)
	return false

func update(g):
	if not enabled:return
	var right=Basis(Vector3.UP,g.yaw)
	var centre=g.pawn.position+Vector3.UP*maxf(.163,[1.362,.926,.37][g.play.stance]*g.identity.factor()+offset)
	centre+=right*Vector3.FORWARD*(.184 if g.play.stance!=2 else .29)
	var direction=right*Vector3(sin(yaw)*cos(elevation),sin(elevation),-cos(yaw)*cos(elevation))
	# Required distance may exceed the available space. Use the optical
	# angle to retain the same framing when the mirror is behind the eye.
	var distance=radius
	var hit=g.cast(centre,centre+direction*(distance+.09))
	if hit:distance=maxf(.293,centre.distance_to(hit.position)-.091)
	eye.fov=minf(98.,rad_to_deg(2.*atan(tan(deg_to_rad(16.5))*radius/distance)))
	eye.look_at_from_position(centre+direction*distance,centre)
