extends "res://verify_frontage.gd"
# Fixed viewpoints. The PSX pass stays active, including at night. Use
# --ward on Forward+ in a disposable copy. --before is a file prefix only.
const ROW=preload("res://market_row.gd")
const HOUSE=preload("res://housing_block.gd")
func walk_to(at):
	g.pawn.position=at+Vector3(0.,.03,1.)
	g.kit.previous=g.pawn.position
	g.region.ensure(g)
	g.motor.stream(g)
	g.terrain.tick(g)
	for i in 5:await physics_frame
	sun(false)

func trip():
	var flags=OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" or not flags.has("--ward"):quit(1);return
	prefix="then_" if flags.has("--before") else "now_"
	change_scene_to_file("res://review.tscn")
	for i in 12:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false);g.running_tests=true
	m=g.motor;port=g.region.port
	m.release(g);g.pawn.hide();g.ui.hide();g.hand_view.hide()
	await walk_to(Vector3.ZERO)
	await frame(Vector3.ZERO,Vector3(4.,1.62,9.01),Vector3(.63,1.54,3.02),"corner",63.)
	await frame(Vector3.ZERO,Vector3(-1.12,1.63,3.21),Vector3(1.15,1.07,-1.17),"provisions",68.)
	await frame(Vector3.ZERO,Vector3(.25,1.59,1.54),Vector3(-1.13,.76,-1.52),"desk",66.)
	await frame(Vector3.ZERO,Vector3(3.04,1.62,-1.72),Vector3(-2.75,1.31,.09),"seat",65.)
	await frame(Vector3.ZERO,Vector3(3.84,1.66,7.13),Vector3(5.11,.82,6.06),"pump",60.)
	await frame(Vector3.ZERO,Vector3(-3.13,1.63,8.64),Vector3(-6.34,1.16,9.55),"verge",63.)
	await walk_to(HOUSE.ENTRY)
	await frame(HOUSE.ENTRY,Vector3(.03,1.62,-1.36),Vector3(-.27,1.35,-7.21),"home")
	await frame(HOUSE.ENTRY,Vector3(4.6,1.63,-4.44),Vector3(6.41,1.25,-6.87),"kitchen")
	await frame(HOUSE.ENTRY,Vector3(6.1,4.82,-7.94),Vector3(7.6,4.25,-9.27),"room")
	var cafe=M.ORIGIN+ROW.HOUSE
	var ward=M.ORIGIN+M.DOORS[M.HOSPITAL]
	await walk_to(cafe)
	await frame(cafe,Vector3(-6.28,1.61,-1.31),Vector3(-4.54,1.32,-5.97),"cafe",68.)
	await frame(cafe,Vector3(-3.18,1.62,-3.71),Vector3(-5.56,1.19,-5.48),"coffee",64.)
	await frame(cafe,Vector3(-11.,1.57,10.67),Vector3(.02,3.,-2.03),"row",65.)
	await frame(cafe,Vector3(-1.26,1.58,6.9),Vector3(17.1,2.15,.53),"shopping",63.)
	await walk_to(ward)
	await frame(ward,Vector3(.12,1.62,-.78),Vector3(0.,1.34,-12.),"triage",68.)
	await frame(ward,Vector3(8.74,1.62,12.),Vector3(.09,3.96,0.),"clinic",60.)
	var store=g.region.landmarks[11].position
	await frame(store,Vector3(-2.,1.71,-2.73),Vector3(0.,1.58,-8.4),"station",64.)
	await frame(store,Vector3(-.15,1.62,-8.72),Vector3(-.52,1.26,-13.88),"till")
	sun(true)
	await frame(store,Vector3(-2.,1.71,-2.73),Vector3(0.,1.58,-8.4),"night_shop",64.,true)
	await frame(ward,Vector3(.12,1.62,-.78),Vector3(0.,1.34,-12.),"night_triage",68.)
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
