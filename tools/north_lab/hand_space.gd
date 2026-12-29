extends RefCounted
# Only adjust camera models here. The actor, shadow, physical muzzle and
# interaction ray stay in world space and continue using their own tests.
const NEAR=.039
const SLACK=.039
var depth=1.
var lower=.0
var query=PhysicsRayQueryParameters3D.new()
var space:PhysicsDirectSpaceState3D
var eye=Transform3D.IDENTITY
var user=RID()
var front=1.
var tested=0

func _init():
	query.collision_mask=1
	query.hit_from_inside=true

func segment(offset:Vector3)->float:
	var length=offset.length()
	if length<.02:return 1.
	query.to=eye*offset
	var hit=space.intersect_ray(query)
	tested+=1
	if hit.is_empty():return 1.
	return clampf((eye.origin.distance_to(hit.position)-SLACK)/length,.061,1.)

func corridor(g,imported):
	var primary=-1. if g.left_hand else 1.
	var long_item=g.play.long_item() or g.play.sword()
	var armed=g.guns.equipped>=0 and not g.held
	var attack=g.lock in ["swing","punch"]
	# Reach changes during the wind-up. Include room for an upcoming pose,
	# even when the skeleton still contains last frame's attachment.
	var reach=.81 if attack else .66
	if long_item:reach=1.51 if attack else 1.15
	if armed:reach={"eagle":.91,"awm":1.32,"barrett":1.56}.get(g.guns.weapon_id,[1.13,1.08,.82,1.25][g.guns.equipped])+g.guns.quiet.extension(g.guns.weapon_id)
	if armed and g.guns.weapon_id in g.guns.Book.GUNS:reach=g.guns.Book.reach(g.guns.weapon_id)+.231+g.guns.quiet.extension(g.guns.weapon_id)
	if g.held:reach=.75
	var x0=-.202
	var x1=.202
	var y0=-.32
	var y1=.008
	if not imported:
		var prop=g.view_item if g.held else g.pov_prop
		if is_instance_valid(prop) and prop.has_meta("hand_box"):
			var bounds=(prop.get_parent().transform*prop.transform)*prop.get_meta("hand_box")
			reach=clampf(maxf(reach,.055-bounds.position.z),.51,1.83)
			x0=clampf(minf(x0,bounds.position.x-.038),-.72,-.14)
			x1=clampf(maxf(x1,bounds.end.x+.038),.14,.72)
			y0=clampf(minf(y0,bounds.position.y-.025),-.55,-.25)
			y1=clampf(maxf(y1,bounds.end.y+.025),.008,.56)
	front=segment(Vector3(0.,0.,-reach))
	var limit=front
	if front<.11:return limit
	# Door jambs, narrow posts and shelves can intercept either elbow
	# without touching the centre ray.
	for x in [x0,x1]:
		limit=minf(limit,segment(Vector3(x,y0,-reach)))
		limit=minf(limit,segment(Vector3(x,y1,-reach)))
		limit=minf(limit,segment(Vector3(x*1.35,-.25,-.485)))
	limit=minf(limit,segment(Vector3(.06*primary,y0,-reach)))
	if y1>.08:limit=minf(limit,segment(Vector3(.06*primary,y1,-reach)))
	return limit

func clear(g):
	if depth<1. or lower>0.:
		g.hand_view.transform=Transform3D.IDENTITY
		g.cam.near=NEAR
	depth=1.
	lower=.0
	tested=0

func fit(g,dt):
	var gun=g.guns.equipped
	var model=g.guns.views[gun] if gun>=0 else null
	var imported=model!=null and model!=g.hand_view and model.visible
	if (not g.hand_view.visible and not imported) or g.placing.pending() or g.region.port.freight.carrying:
		clear(g)
		return
	if user!=g.pawn.get_rid():
		user=g.pawn.get_rid()
		query.exclude=[user]
	eye=g.cam.global_transform
	space=g.get_world_3d().direct_space_state
	query.from=eye.origin
	tested=0
	var desired=corridor(g,imported)
	# Close immediately. Ease out to avoid flicker at a door edge.
	depth=minf(desired,move_toward(depth,1.,dt*4.9))
	var down=(1.-smoothstep(.18,.86,front)) if not imported and not g.guns.ads and g.lock=="" else .0
	lower=move_toward(lower,down,dt*7.2)
	g.cam.near=maxf(.0045,NEAR*depth)
	if imported:
		g.hand_view.transform=Transform3D.IDENTITY
		# Muzzle clearance may have already reduced an authored view.
		var prior=g.guns.clearance.view_depth if g.guns.clearance.tuck>.0 and not g.guns.ads else 1.
		var ratio=minf(1.,depth/prior)
		if ratio<1.:
			model.transform=Transform3D(model.basis.scaled(Vector3.ONE*ratio),model.position*ratio)
		return
	var offset=Basis(Vector3.RIGHT,-.112*lower)
	g.hand_view.transform=Transform3D(offset.scaled(Vector3.ONE*depth),Vector3.ZERO)
