extends CharacterBody3D
var health:=100.
var max_health:=100.
var dead:=false
var avatar:Node3D
var kind:=""
var delay:=0.
var speed:=0.
var fuel:=100.
var missing:Array=[]
var momentum:=Vector3.ZERO

func setup(pos:Vector3,dims:Vector3,box:=false):
	position=pos
	floor_snap_length=.55
	floor_max_angle=1.05
	var c:=CollisionShape3D.new()
	if box:
		var s:=BoxShape3D.new()
		s.size=dims
		c.shape=s
	else:
		var s:=CapsuleShape3D.new()
		s.height=dims.y
		s.radius=dims.x*.5
		c.shape=s
	c.position.y=dims.y*.5
	add_child(c)
func dress(n:Node3D):
	if avatar:avatar.free()
	avatar=n
	add_child(n)

func advance(d:float,flat:Vector3):
	velocity=flat+Vector3.UP*(velocity.y-21.*d)
	if is_on_floor() and velocity.y<0:velocity.y=-.5
	var before:=position
	move_and_slide()
	if position.x<6. or position.z<6. or position.x>4090. or position.z>3066. or position.y<.16:
		position=before
		velocity=Vector3.ZERO
		speed=0.
