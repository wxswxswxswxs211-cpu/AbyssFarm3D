extends SceneTree
# Data texture, not a backdrop. Rebuild under --headless after edits to
# the permanent coastline, elevation profiles and road grades. No imports.
const P=preload("res://coast_plan.gd")
const STEP=40.
const WIDTH=401
const HEIGHT=345
const ATLAS="res://relief_grid.png"

static func read_grid()->Image:
	var tex=Image.new()
	if tex.load_png_from_buffer(FileAccess.get_file_as_bytes(ATLAS))!=OK:return null
	return tex

static func sample(image:Image,x:int,z:int):
	var c=image.get_pixel(x,z)
	return (c.r8*256+c.g8)*.02-96.

func _initialize():
	P.setup()
	var field=PackedFloat32Array()
	field.resize(WIDTH*HEIGHT)
	for j in HEIGHT:
		var z=P.REGION.position.y+j*STEP
		for i in WIDTH:
			field[j*WIDTH+i]=P.height(P.REGION.position.x+i*STEP,z)
	var grid=Image.create(WIDTH,HEIGHT,false,Image.FORMAT_RGBA8)
	for j in HEIGHT:
		for i in WIDTH:
			var k=j*WIDTH+i
			var a=field[k-1] if i else field[k]
			var b=field[k+1] if i+1<WIDTH else field[k]
			var c=field[k-WIDTH] if j else field[k]
			var d=field[k+WIDTH] if j+1<HEIGHT else field[k]
			var normal=Vector3(a-b,2.*STEP,c-d).normalized()
			var q=roundi(50.*(field[k]+96.))
			assert(q>0 and q<65535)
			grid.set_pixel(i,j,Color8(q>>8,q&255,roundi(127.*normal.x)+128,roundi(127.*normal.z)+128))
	var rc=grid.save_png(ATLAS)
	print("GRID ",WIDTH," x ",HEIGHT," ",ATLAS," ",rc)
	quit(int(rc!=OK))
