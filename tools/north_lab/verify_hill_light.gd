extends "res://verify_hinterlight.gd"
# Grounded camera seats at the same map coordinates before and after a
# survey revision. The ridge and the coast use the actual streaming queue.
const SEATS=[
	["saddle",-2350.,-4850.,1.62,Vector3(-1.,.15,-.76),9.16,1,8,58.],
	["curve",-1844.,-4850.,38.,Vector3(-1.6,-.22,-.66),15.33,0,8,53.],
	["divide",-3340.,-5770.,2.,Vector3(1.21,-.36,.87),13.54,0,10,55.],
	["shelf",-3520.,-5380.,112.,Vector3(.43,.07,-1.),15.23,0,9,59.],
	["watch",775.,-5670.,53.,Vector3(.12,-.09,-1.),9.13,1,8,52.],
	["divide_e",822.,-5810.,3.,Vector3(-.74,-.099,.93),16.14,0,8,60.],
	["ravine",-3320.,-5705.,1.77,Vector3(.1,-.41,1.),12.43,0,10,53.],
	["horizon",-3340.,-5770.,48.,Vector3(.14,-.41,1.),14.76,0,10,58.],
	["haze",-3340.,-5770.,48.,Vector3(.14,-.41,1.),14.76,4,10,58.],
	["coomb",730.,-5560.,65.,Vector3(-1.,-.15,.083),13.34,0,10,51.],
	["steps",-3520.,-5380.,112.,Vector3(.43,.07,-1.),9.03,1,23,56.],
	["crest",-2106.,-4838.,174.,Vector3(-1.4,-.791,-.45),15.9,0,8,57.],
	["overlook",-1123.,-1342.,12.,Vector3(.6,-.123,-1.),12.2,0,9,60.],
	["viaduct",-1380.,3664.,78.,Vector3(.32,-.62,.75),11.84,0,18,56.],
	["wood",1357.,-631.,5.,Vector3(-.984,-.148,.21),9.92,0,10,53.],
	["break",-2410.,-4490.,79.,Vector3(-.68,-.532,.41),14.11,0,7,60.]
]
func picture(key):
	if key!="haze":
		await super.picture(key)
		return
	# This aerial camera is 48 m over the summit, outside an 18 m
	# visibility envelope. The expected signal is near-uniform air.
	await t.wait_frames(5)
	await RenderingServer.frame_post_draw
	var im=root.get_texture().get_image()
	t.check(im.save_jpg(proof.path_join(stamp+key+".jpg"),.977)==OK,"view "+stamp+key)
	t.check(g.zone.env.fog_depth_end<20.,"summit hidden by fog before the ground plane")

func compare():
	var flags=OS.get_cmdline_user_args()
	fast=flags.has("--quick")
	stamp="hillA_" if flags.has("--before") else "hillB_"
	if flags.has("--hd"):
		root.size=Vector2i(1920,1080)
		stamp="hd_"+stamp
		await t.wait_frames(6)
	for row in SEATS:
		if flags.has("--quick") and not row[0] in ["saddle","shelf","divide","overlook"]:continue
		var at=await stage(row[1],row[2])
		await frame(row[0],at,Vector3.UP*row[3],row[4],row[5],row[6],row[7],row[8])
		if row[0]=="saddle":
			var best=INF
			var seat=Vector3.ZERO
			var radius=.0
			for cell in g.region.cells.values():
				for draw in cell.trees.get_children():
					if not draw.has_meta("shard"):continue
					for i in draw.multimesh.instance_count:
						var rock=draw.global_transform*draw.multimesh.get_instance_transform(i)
						var d=at.distance_squared_to(rock.origin)
						if d<best and rock.basis.x.length()>1.85:
							best=d
							seat=rock.origin
							radius=rock.basis.x.length()
			if best<INF:
				await frame("moraine",seat,Vector3(-1.,.896,1.69)*radius,Vector3(1.,-.681,-1.69)*radius,14.3,0,10,48.)
	if not flags.has("--before") and not fast and data.has("haze"):
		t.check(data.haze.z-data.haze.x<.027 and data.haze.y>.24 and data.haze.y<.89,"intact fog bank")
		t.check(data.horizon.z-data.horizon.x>data.haze.z-data.haze.x+.037,"read distant terrain in clear air and lose it to fog")
