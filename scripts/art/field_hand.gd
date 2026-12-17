extends Node3D
const Field=preload("res://scripts/world/world_builder.gd")
func _ready():
	var b:=Field.new(self)
	const g="torch"
	var p:=Vector3(.262,-.171,-.393)
	var dir:=Vector3(-.275,.18,-1).normalized()
	b.beam(g,"metal_dark",p-dir*.114,p+dir*.128,.033,12)
	for j in 13:
		var q:=p+dir*(.012*j-.08)
		b.beam(g,"rubber",q,q+dir*.006,.036,12)
	b.beam(g,"metal_dark",p+dir*.097,p+dir*.147,.038,12,.067)
	b.beam(g,"rubber",p+dir*.147,p+dir*.205,.069,12)
	for j in 4:
		var t:=p+dir*(.146+.016*j)
		b.beam(g,"metal_dark",t,t+dir*.006,.072,12)
	b.beam(g,"camo",Vector3(.335,-.32,-.14),Vector3(.282,-.214,-.341),.093,9,.061)
	b.beam(g,"cloth",Vector3(.292,-.235,-.293),Vector3(.286,-.215,-.326),.07,9,.066)
	b.sculpt(g,"rubber",Field.T(p+Vector3(.025,-.041,.012)),ArtKit.blob_mesh(Vector3(.067,.051,.075)))
	for i in 4:
		var knuckle:=p+dir*(i*.025-.054)
		b.beam(g,"#403a32",knuckle+Vector3(.05,-.026,0),knuckle+Vector3(.034,.022,0),.018,7,.016)
		b.beam(g,"#322f2b",knuckle+Vector3(.034,.022,0),knuckle+Vector3(-.016,.038,0),.016,7,.014)
		b.beam(g,"rubber",knuckle+Vector3(-.016,.038,0),knuckle+Vector3(-.035,.009,0),.015,7,.011)
	b.beam(g,"rubber",p+Vector3(-.02,-.056,.041),p+Vector3(-.049,-.016,-.01),.024,8,.021)
	b.commit()
	for m in find_children("*","MeshInstance3D",true,false):
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
