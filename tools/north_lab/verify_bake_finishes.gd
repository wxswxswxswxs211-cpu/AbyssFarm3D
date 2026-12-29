extends SceneTree
# Legacy comparison only. Use verify_weave.gd for the current set.
# Write old single-channel patterns to a proof subdirectory with
# godot --headless -s verify_bake_finishes.gd. No third-party textures.
const W=384
const TYPES=["lime","oil","enamel","lino","perforated","aggregate","veneer","linen"]
var random=RandomNumberGenerator.new()
var gradients=[]
func grid(nx:int,ny:int):
	var field=PackedFloat32Array()
	field.resize(nx*ny)
	for i in field.size():field[i]=random.randf_range(-1.,1.)
	gradients.append([nx,ny,field])
func sample(id:int,x:int,y:int)->float:
	var a=gradients[id]
	var nx:int=a[0]
	var ny:int=a[1]
	var area:PackedFloat32Array=a[2]
	var px:float=float(x)*nx/W
	var py:float=float(y)*ny/W
	var ix=floori(px)
	var iy=floori(py)
	var dx=(ix+1)%nx
	var dy=(iy+1)%ny
	var u=smoothstep(0.,1.,px-ix)
	var v=smoothstep(0.,1.,py-iy)
	return lerpf(lerpf(area[ix+iy*nx],area[dx+iy*nx],u),lerpf(area[ix+dy*nx],area[dx+dy*nx],u),v)
func paint(kind:String)->Error:
	gradients.clear()
	grid(5,5)
	grid(17,17)
	grid(65,65)
	grid(24,3)
	grid(8,8)
	grid(8,8)
	var bytes=PackedByteArray()
	bytes.resize(W*W*3)
	for y in W:
		for x in W:
			var cloud=sample(0,x,y)
			var patch=sample(1,x,y)
			var grain=sample(2,x,y)
			var noise=random.randf_range(-1.,1.)
			var value=226.+cloud*10.+patch*6.+noise*4.
			var tint=sample(3,x,y)
			var ochre=.0
			match kind:
				"lime":
					value+=grain*6.+tint*2.8
					var peel=smoothstep(.76,1.13,grain*.18+patch*.37+cloud*.51+noise*.17)
					value-=peel*49.
					ochre=peel*8.+cloud*1.6
				"oil":
					value+=grain*3.+tint*4.5
					if grain*.39+noise*.41+cloud*.27<-.947:value-=26.
				"enamel":
					value=234.+cloud*6.+grain*2.+noise*3.+tint*3.
					if noise>.972 and patch>.72:value-=21.
				"lino","perforated":
					var i=x%48
					var j=y%48
					var cell=sample(4,x-i,y-j)
					var seam=mini(mini(i,j),mini(47-i,47-j))
					if kind=="lino":
						value=229.+cell*5.+cloud*7.+grain*4.+noise*7.+patch*3.5
						ochre=sample(5,x-i,y-j)*2.2
						if noise<-.86:value-=11.
						if i==0 or j==0:value-=19.+noise*4.
						if i==47 or j==47:value+=3.5
					else:
						value=235.+cell*3.+cloud*3.5+grain*2.+noise*4.
						if i==0 or j==0:value-=26.
						elif seam==0:value-=8.
						elif (x+2*y)%4==1 and y%3==1:value-=9.
						ochre=smoothstep(.59,.9,cloud*.64+patch*.26+grain*.15)*4.
						value-=ochre*2.
				"aggregate":
					value=219.+cloud*11.+grain*8.+noise*9.+patch*8.
					if noise<-.88:value-=14.
					if noise>.91:value+=8.
					ochre=tint*1.2
				"veneer":
					var line=sin(float(x)*TAU*48./W+grain*.67+tint*3.)
					value=211.+tint*13.+line*9.+noise*4.+cloud*4.+patch*4.
					ochre=line*2.+tint*3.
				"linen":
					value=226.+cloud*6.+patch*6.+noise*6.+grain*4.
					if (x+y)%2==1:value-=9.
					if y%4==3:value-=3.
			var start=(x+y*W)*3
			bytes[start]=clampi(roundi(value+ochre),0,255)
			bytes[start+1]=clampi(roundi(value),0,255)
			bytes[start+2]=clampi(roundi(value-ochre*1.43),0,255)
	var image=Image.create_from_data(W,W,false,Image.FORMAT_RGB8,bytes)
	return image.save_png(ProjectSettings.globalize_path("res://../proof/legacy/"+kind+".png"))
func _initialize():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../proof/legacy"))
	for i in TYPES.size():
		random.seed=41284+i*39
		if paint(TYPES[i])!=OK:quit(1);return
		print("PASS  ",TYPES[i])
	print("RESULT ",TYPES.size()," checks, 0 failures")
	quit()
