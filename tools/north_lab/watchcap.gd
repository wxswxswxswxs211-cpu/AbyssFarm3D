extends RefCounted
# Rest-space measurements in millimetres, in survivor selection order.
# Each row is the centre of the rear hem (x, y, z), width and depth.
const FITS=[[0,1674,-66,212,257],[0,1675,-68,194,253]]
var origin:Vector3
var size:Vector3

func attach(g,index):
	var f=FITS[index]
	origin=Vector3(f[0],f[1],f[2])*.001
	size=Vector3(f[3],maxi(1828-f[1],142),f[4])*.001
	var rest=g.rig.get_bone_global_rest(g.rig.find_bone("head"))
	# zone.fit already floors and centres the mesh. Cancel the joint's rest
	# translation AND rotation, then allow the socket to follow head motion.
	var dims=g.zone.bounds(g.cap).size
	g.cap.transform=rest.affine_inverse()*Transform3D(Basis.from_scale(size/dims),origin)
	# Centre each optional hairstyle on the same skull, inside the growth rig.
	for part in g.looks.hair.get_children():
		part.scale=Vector3(size.x/.207,1.,size.z/.251)
		part.position=Vector3(origin.x,.007,origin.z-rest.origin.z+.018*part.scale.z)
