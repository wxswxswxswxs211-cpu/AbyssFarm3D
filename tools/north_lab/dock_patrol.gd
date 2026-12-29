extends "res://cedar_patrol.gd"

# The workers' canteen has the same south-facing door as the Cedar flats.
# Its block streams independently of the main port crossroads.
const BEATS={
	"dock_hall":[0,Vector2(0.,-7.5),Vector2(0.,-3.1)],
	"dock_apron":[1,Vector2(-10.,8.),Vector2(10.,8.)]
}

static func sync_dock(e):
	var dock=e.g.region.port.dock
	var loaded=is_instance_valid(dock.leaf) and e.g.pawn.position.distance_squared_to(dock.DOOR)<=108.*108.
	stream_building(e,dock,BEATS,BEATS.keys() if loaded else [],e.DOCK)

func beat_endpoint()->Vector3:
	return spot(site,BEATS[station][corner+1])

# The two cross aisles run between the table rows. Return to the central
# aisle before changing rows, including on the way back to an idle beat.
func corridor(start:Vector3,end:Vector3):
	var a=start-site.DOOR
	var b=end-site.DOOR
	var from_side=absf(a.x)>1.37
	var to_side=absf(b.x)>1.37
	if not from_side and not to_side:return
	var za=-3.6 if a.z> -5.55 else -7.5
	var zb=-3.6 if b.z> -5.55 else -7.5
	if from_side and absf(a.z-za)>.22:search_path.append(spot(site,Vector2(a.x,za)))
	if not (from_side and to_side and za==zb):
		if from_side:search_path.append(spot(site,Vector2(.085,za)))
		if to_side:search_path.append(spot(site,Vector2(.085,zb)))
	if to_side and absf(b.z-zb)>.22:search_path.append(spot(site,Vector2(b.x,zb)))
