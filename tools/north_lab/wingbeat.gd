extends RefCounted
const X=Vector3.RIGHT
const SIDES=[-1.,1.]
# Switched at different distances to avoid swapping geometry every time a
# perched bird or the camera sways over one threshold.
static func render(n,t,wing,stride,peck,distance=.0,glide=-1.,cycle=-1.):
	var kind=n.get_meta("species")
	var large=kind in ["rook","pheasant"]
	var edge=23. if large else 14.
	var body=n.get_node("Body")
	var far=n.get_node("Far")
	if distance>edge+1.5 or distance<edge-1.5:
		body.visible=distance<=edge
		far.visible=not body.visible
	var hz=4.85 if kind=="rook" else 6.25 if large else 9.25
	var theta=t*TAU*hz if cycle<0. else cycle
	var sail=smoothstep(.23,.88,sin(t*(3.02 if large else 4.21)))*(.84 if large else .6) if glide<0. else glide
	var run=sin(stride)*(1.-wing)
	var raise=smoothstep(.36,.97,sin(t*3.63+.32*cos(t*4.46)))*peck*(1.-wing)
	pose(n,t,wing,run,raise,sail,theta)

static func pose(n,t,wing,run,lower,sail,theta):
	# The downstroke is broad. On the return stroke the wrist lags, and
	# the primaries sweep back to clear the chest. Smaller amplitude on glide.
	var far=n.get_node("Far")
	var detailed=not far.visible
	var body=n.get_node("Body") if detailed else far
	var lift=(sin(theta)+.081*sin(theta*2.))*(1.-sail)
	var fold=maxf(.0,cos(theta))*(1.-sail)
	var delayed=sin(theta-.74)*(1.-sail)
	var flight=wing>.012
	var beat=wing*(.091+lift*.823+.026*sail)
	var crow=n.get_meta("species")=="rook"
	var fowl=n.get_meta("species")=="pheasant"
	var rate=.768 if fowl else .281 if crow else .614
	var offset=(.013*absf(run)+.0016*sin(4.01*t))*(1.-wing)-.011*lift*wing
	if detailed:
		body.position.y=.193+offset
		body.rotation.x=.017*sin(t*2.4)-.107*wing-lower*rate
		var head=body.get_node("Head")
		head.rotation=Vector3(-.813*lower+.16*wing,.694*sin(2.*t)*cos(1.047*t)*(1.-wing)*(1.-.86*lower),.091*sin(1.6*t)*(1.-wing)*(1.-.8*lower))
		head.position=head.get_meta("anchor")-body.get_meta("anchor")+Vector3(.0,-.018*lower-(.052 if fowl else .014)*wing,-(.073 if fowl else .028)*wing)
		var train=body.get_node("Train")
		train.rotation.x=-.066*sin(t*2.75)+wing*(.169+.081*delayed)
		train.scale.x=1.+wing*(.517-.206*sail)
	else:
		body.position.y=offset
		body.get_node("Feet").visible=wing<.5
	for side in SIDES:
		var left=side<0.
		var panel=body.get_node("West" if left else "East")
		if detailed:
			var leg=body.get_node("L" if left else "R")
			leg.rotation.x=lerpf(.666*side*run+lower*rate,-1.856,wing)
			var anchor=leg.get_meta("anchor")-body.get_meta("anchor")
			leg.position=anchor.lerp(Basis(X,lower*rate)*anchor,lower)+Vector3(.0,.018,.022)*wing
			var closed=body.get_node("FoldL" if left else "FoldR")
			closed.visible=wing<.67
			closed.scale.y=1.-smoothstep(.23,.69,wing)*.767
			closed.scale.x=closed.scale.y
			panel.get_node("Fan").rotation=Vector3(-.098*fold,-side*(.421*fold+.52*(1.-wing)),side*wing*(delayed*.404-.332*lift-.121))
		panel.visible=flight
		panel.rotation=Vector3(.097-.089*lift,-side*(1.38*(1.-wing)+.137*fold),side*beat)
		panel.scale=Vector3(.27+.73*wing,1.,.227+.773*wing)
		if crow:panel.rotation.y-=side*.037*sail

# The district and hostile corvids use AnimationPlayer, the latter on a
# manual clock. Bake the identical transforms once and share the library.
static func clips(n):
	var lib=AnimationLibrary.new()
	for name in ["Peck","Takeoff","Land","Fly","Glide"]:
		var a=Animation.new()
		a.length=2.86 if name=="Peck" else .478 if name in ["Takeoff","Land"] else .215 if name=="Fly" else 1.04
		a.loop_mode=Animation.LOOP_NONE if name in ["Takeoff","Land"] else Animation.LOOP_LINEAR
		var paths=["Body","Body/Head","Body/Train","Body/FoldL","Body/FoldR","Body/L","Body/R","Body/West","Body/East","Body/West/Fan","Body/East/Fan"]
		var parts=[]
		for path in paths:
			var m=n.get_node(path)
			for slot in ["quaternion","position","scale","visible"]:
				if slot=="position" and path not in ["Body","Body/Head","Body/L","Body/R"]:continue
				if slot=="scale" and path not in ["Body/Train","Body/West","Body/East","Body/FoldL","Body/FoldR"]:continue
				if slot=="visible" and path not in ["Body/West","Body/East","Body/FoldL","Body/FoldR"]:continue
				if slot=="quaternion" and path in ["Body/FoldL","Body/FoldR"]:continue
				var type=Animation.TYPE_ROTATION_3D if slot=="quaternion" else Animation.TYPE_POSITION_3D if slot=="position" else Animation.TYPE_SCALE_3D if slot=="scale" else Animation.TYPE_VALUE
				var track=a.add_track(type)
				a.track_set_path(track,NodePath(path+(":visible" if slot=="visible" else "")))
				if slot=="visible":a.track_set_interpolation_type(track,Animation.INTERPOLATION_NEAREST)
				parts.append([track,m,slot])
		var frames=44 if name=="Peck" else 22 if name in ["Takeoff","Land"] else 14
		for j in frames+1:
			var f=float(j)/frames
			var wave=f*TAU
			var wing=.0 if name=="Peck" else smoothstep(.0,.362,f) if name=="Takeoff" else 1.-smoothstep(.635,.994,f) if name=="Land" else 1.
			var down=smoothstep(.44,.994,sin(2.*wave-.8)) if name=="Peck" else .0
			var look=2.34*sin(wave)+.57*sin(wave*2.) if name=="Peck" else .414*sin(wave)
			pose(n,look,wing,.0,down,.955 if name=="Glide" else .0,wave*(2. if name in ["Takeoff","Land"] else 1.))
			for tr in parts:a.track_insert_key(tr[0],a.length*f,tr[1].get(tr[2]))
		lib.add_animation(name,a)
	render(n,.0,.0,.0,.0)
	return lib
