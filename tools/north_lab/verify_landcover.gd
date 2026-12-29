extends "res://verify_coast.gd"
# Use both headless and Forward+ with --coast in a disposable copy.
const Land=preload("res://field_surfaces.gd")

func texture_set():
	var book=g.terrain.field
	var distinct={}
	for tag in Land.SHEETS:
		var plate=book.maps[tag]
		var colour=plate.get_image()
		var spec=Land.SHEETS[tag]
		var n=int(spec[2])
		var mask=spec[1]<=0.
		var waves=tag=="wavelet"
		t.check(colour and colour.get_size()==Vector2i(n,n) and not distinct.has(plate) and colour.has_mipmaps() and colour.get_mipmap_count()>=8,tag+" pigment and oblique mips")
		distinct[plate]=true
		var contour=book.maps.get(tag+"_nr")
		if not mask:
			t.check(contour and not distinct.has(contour) and contour.get_width()==n and contour.get_image().get_mipmap_count()==colour.get_mipmap_count(),tag+" relief pair")
			distinct[contour]=true
		var nr=contour.get_image() if contour else null
		if colour.is_compressed():t.check(colour.decompress()==OK,tag+" readable colour")
		if nr and nr.is_compressed():t.check(nr.decompress()==OK,tag+" readable relief")
		var delta=0.
		var step_count=0
		var range_l=Vector2(1.,0.)
		var range_r=range_l
		var deviation=.0
		var wrap=.0
		for y in range(0,n,5):
			for x in range(0,n,4):
				var c=colour.get_pixel(x,y).get_luminance()
				range_l=Vector2(minf(c,range_l.x),maxf(c,range_l.y))
				delta+=absf(c-colour.get_pixel((x+1)%n,y).get_luminance())
				delta+=absf(c-colour.get_pixel(x,(y+1)%n).get_luminance())
				step_count+=2
				if nr:
					var r=nr.get_pixel(x,y)
					range_r=Vector2(minf(r.b,range_r.x),maxf(r.b,range_r.y))
					deviation=maxf(deviation,Vector2(r.r-.5,r.g-.5).length())
		for i in n:
			wrap+=absf(colour.get_pixel(0,i).get_luminance()-colour.get_pixel(n-1,i).get_luminance())
			wrap+=absf(colour.get_pixel(i,0).get_luminance()-colour.get_pixel(i,n-1).get_luminance())
		wrap/=2.*n
		delta/=float(step_count)
		print("LAND ",tag," adjacent=",snappedf(delta,.0001)," border=",snappedf(wrap,.0001)," luma=",range_l," tilt=",snappedf(deviation,.001))
		t.check(range_l.y-range_l.x>.058 and wrap<delta*1.72+.001 and (mask or waves or delta<.047),tag+" structure and unbroken repeat edges")
		if not mask:t.check(deviation>.01 and range_r.y-range_r.x>.012,tag+" nonconstant normals and roughness")
	t.check(distinct.size()==17 and distinct.size()==book.maps.size(),"distinct landscape channels")

func material_set():
	var region=g.region
	var book=g.terrain.field
	var use_by={"season_earth":g.terrain.ground,"season_asphalt":g.terrain.pavement,
		"season_ripple":g.terrain.rain_marks,"coast_ground":region.surface,"coast_sea":region.ocean.material_override}
	for name_ in use_by:
		var mat=use_by[name_]
		var code=mat.shader.code
		t.check(not code.contains("// @field_blend") and not code.contains("sampler2D grain ") and mat.get_shader_parameter("catchment_map")==book.maps.catchment,name_+" independent weather distribution")
		for tag in Land.ROOTS[name_]:
			var span=mat.get_shader_parameter(tag+"_metres")
			t.check(mat.get_shader_parameter(tag+"_map")==book.maps[tag] and mat.get_shader_parameter(tag+"_nr")==book.maps[tag+"_nr"] and is_equal_approx(span,Land.SHEETS[tag][1]),name_+" "+tag+" physical span and shared references")
	var ocean=region.ocean.material_override
	t.check(ocean.get_shader_parameter("bed_levels")==region.sea_levels and not ocean.shader.code.contains("ALPHA="),"opaque water before postprocessing")
	t.check(region.ocean.mesh.size.x/(region.ocean.mesh.subdivide_width+1)==region.STEP,"wave vertices stay registered across 100 m relocations")

func samples(z):
	var world=g.region
	var x=P.shore(z)
	g.pawn.position=Vector3(x-9.,P.height(x-9.,z)+.07,z)
	world.ensure(g)
	for f in 5:
		world.tick(g,.02)
		await process_frame
	# The headless renderer keeps the allocation image when update()
	# is called. Assert the pending CPU data there. A Forward+ run must
	# additionally read back and match the actual uploaded RF texture.
	var raster=world.sea_levels.get_image() if DisplayServer.get_name()!="headless" else null
	var n=world.WIDTH
	var ring=world.SOUNDINGS
	var tile_count=0
	var cpu=.0
	var drift=.0
	var crossing=[false,false]
	var margin=[0,0,0]
	var pigment_drift=0.
	var mismatch=0
	for key in world.cells:
		if key.x*world.CELL<4000.:continue
		if Vector2i(P.cell_at(x,z)-key).length()>2.:continue
		var patch=world.cells[key]
		var base=Vector2i(posmod(key.x,ring),posmod(key.y,ring))*n
		if patch.paint.get_shader_parameter("sod_map")!=g.terrain.field.maps.sod:mismatch+=1
		tile_count+=1
		var bank=patch.node.get_child(0).mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
		if bank==null or bank.size()<n*n:
			t.check(false,"coastal surface missing shoreline weights")
			continue
		for j in n:
			var cut=P.shore(key.y*world.CELL+j*world.STEP)
			for i in n:
				var expected=1.-smoothstep(48.,116.,cut-key.x*world.CELL-i*world.STEP)
				var strength=bank[i+j*n].x
				pigment_drift=maxf(pigment_drift,absf(strength-expected))
				margin[0 if strength<.001 else (2 if strength>.999 else 1)]+=1
				var sample=patch.heights[i+j*n]
				cpu=maxf(cpu,absf(world.sea_floor.get_pixelv(base+Vector2i(i,j)).r-sample))
				if raster:drift=maxf(drift,absf(raster.get_pixelv(base+Vector2i(i,j)).r-sample))
				crossing[1 if sample>P.SEA else 0]=true
	t.check(pigment_drift<.0001 and margin.min()>0,"lawn, dune and beach weights at "+str(z)+" "+str(margin))
	t.check(world.ocean.visible and tile_count>=9 and crossing.all(func(d):return d),"survey covers both sides of beach at "+str(z))
	print("BED ",z," raster ",str(drift) if raster else "n/a"," cpu ",cpu," dirty ",world.sounding_dirty)
	t.check(cpu<.00015 and not world.sounding_dirty,"submitted bank equals collision survey at "+str(z))
	if DisplayServer.get_name()!="headless":
		t.check(raster and drift<.00015,"rendered bank equals collision survey at "+str(z))
	t.check(mismatch==0,"terrain shares pigment across all resident tiles at "+str(z))

func trip():
	if not OS.get_cmdline_user_args().has("--coast") or FileAccess.file_exists("user://tishina_auto.json"):quit(2);return
	change_scene_to_file("res://review.tscn")
	for i in 11:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false);g.running_tests=true
	texture_set()
	material_set()
	for z in [2240.,-961.,-3254.,5496.,2240.]:await samples(z)
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
