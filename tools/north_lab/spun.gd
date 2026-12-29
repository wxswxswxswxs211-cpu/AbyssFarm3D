extends "res://field_mesh.gd"

# Each entry is [height, width radius, depth radius, pigment, atlas cell].
# A new finish starts on the strip BELOW that ring. Reuse the same
# boundary for both surfaces, even on a ledge or an inset face.
func casing(rows,n=12,cap=-1,labels=[],sweep_height=.0):
	var old=[]
	for j in rows.size():
		var row=rows[j]
		var ring=[]
		var mid=Y*row[0]
		var stock=row[4]
		var tint=row[3]
		var label=stock in labels
		for i in n:
			var a=i*TAU/n
			ring.append(mid+Vector3(row[1]*cos(a),.0,row[2]*sin(a)))
		for i in n:
			var k=(i+1)%n
			var a=ring[i];var b=ring[k]
			if j:
				var repeat=2 if label else 1
				var u=float(i*repeat%n)/n
				var u1=u+float(repeat)/n
				if label:
					u=1.-u;u1=1.-u1
				# Follow the profile even when it turns inward at the
				# reflector. Flipping toward the radius here inverts a lip.
				var normal=(b-a).cross(old[i]-a).normalized()
				var pigment=Color(tint)
				# Continuous glass from heel to lip. Repeating a full UV
				# cell on every shoulder ring creates horizontal stripes.
				var v=1.-mid.y/sweep_height if sweep_height>.0 else .0
				var v0=1.-old[i].y/sweep_height if sweep_height>.0 else 1.
				# Fixed normal for the four corners of a low-poly facet.
				put_verts([a,normal,Vector2(u,v),pigment,stock],[b,normal,Vector2(u1,v),pigment,stock],[old[k],normal,Vector2(u1,v0),pigment,stock])
				put_verts([a,normal,Vector2(u,v),pigment,stock],[old[k],normal,Vector2(u1,v0),pigment,stock],[old[i],normal,Vector2(u,v0),pigment,stock])
			if j==0 or j==rows.size()-1:
				var up=-1. if j==0 else 1.
				var half=Vector2(.5,.5)
				var sz=Vector2(.45/row[1],up*.45/row[2])
				facet(mid,a,b,half,half+Vector2(a.x,a.z)*sz,half+Vector2(b.x,b.z)*sz,Y*up,Color(tint if cap<0 else WHITE),stock if cap<0 else cap)
		old=ring

func put_verts(p,q,r):
	if (q[0]-p[0]).cross(r[0]-p[0]).dot(p[1]+q[1]+r[1])>.0:
		var tmp=q;q=r;r=tmp
	for v in [p,q,r]:corner(v[0],v[1],v[2],v[3],v[4])

func seam(a,b):
	for i in range(a.size()-1):
		put_verts(a[i],a[i+1],b[i+1])
		put_verts(a[i],b[i+1],b[i])
