extends Control
# Full-aperture optics, drawn in the same logical frame as the reticle.
# Leave the HUD outside the lit glass, on the matte black eyecup.
var heavy=false
var shock=0.
func show_glass(key,kick):
	var amount=snappedf(kick,.002)
	if not visible or (key=="barrett")!=heavy or shock!=amount:
		heavy=key=="barrett";shock=amount
		queue_redraw()
	show()
func _draw():
	var c=size*.5
	var r=327.-shock*346. if heavy else 347.-shock*295.
	var ink=Color("151717")
	var rim=Color("07090b")
	var last=Vector2.RIGHT
	for i in range(1,129):
		var next=Vector2.from_angle(TAU*i/128.)
		draw_colored_polygon(PackedVector2Array([c+last*(r-1.),c+last*914.,c+next*914.,c+next*(r-1.)]),rim)
		last=next
	for j in 10:
		draw_arc(c,r+.7-3*j,0,TAU,128,Color(.04,.055,.07,.73*pow(1.-.1*j,3)),4.)
	draw_arc(c,r+4,0,TAU,128,Color("414749"),2.)
	draw_arc(c,r+9,0,TAU,128,Color("222a2d"),4.)
	draw_arc(c,r+21,3.6,5.3,42,Color("212326"),2.)
	draw_arc(c,r-9.,3.98,4.76,46,Color("c8e2e21d"),2.)
	draw_arc(c,r+11.,.56,2.46,64,Color("403f3c"),1.)
	for v in [Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN,Vector2.UP]:
		draw_line(c+v*3.,c+v*(r-2.),ink,1.3)
		if v!=Vector2.UP:draw_line(c+v*158.,c+v*(r-1.),ink,5.)
		for j in range(1,8):
			var p=c+v*j*19.
			var d=v.orthogonal()*(7. if j%2==0 else 3.)
			draw_line(p-d,p+d,ink,1.4)
			if heavy and v==Vector2.DOWN:
				for k in range(-j,j+1):
					if k:draw_circle(p+Vector2(k*19,0),1.6,ink)
	draw_circle(c,1.4,Color("e5dec6"))
	draw_arc(c,2.2,0,TAU,12,ink,1.)
	if not heavy:
		for v in [-1.,1.]:
			for j in [2,4,6]:
				draw_circle(c+Vector2(v*j*19,0),2.25,ink)
