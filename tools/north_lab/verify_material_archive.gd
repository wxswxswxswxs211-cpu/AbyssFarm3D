extends SceneTree
# Inspect the shipped bytes independently of the baking directory. Run again
# with -- --masters next to the offline proofs to check the decoded error.
const Room=preload("res://shore_materials.gd")
const Land=preload("res://field_surfaces.gd")
var checks=0
var failed=0
var master_bytes=0
var bytes=0
var load_us=0
var master_us=0
var maxima=Vector2.ZERO
var cache=Room.new()

func check(ok,tag):
	checks+=1
	if not ok:failed+=1
	print("PASS  " if ok else "FAIL  ",tag)

func grade(id:String,scaled:Image,is_relief:bool):
	var start=Time.get_ticks_usec()
	var master=Image.load_from_file(ProjectSettings.globalize_path("res://../proof/"+id+".png"))
	if not master or master.get_size()!=scaled.get_size() or master.generate_mipmaps()!=OK:
		check(false,"missing master "+id)
		return
	master_us+=Time.get_ticks_usec()-start
	master_bytes+=master.get_data_size()
	if scaled.is_compressed() and scaled.decompress()!=OK:
		check(false,"reading "+id)
		return
	var score=0.
	var n=0
	for y in range(1,master.get_height(),5):
		for x in range(3,master.get_width(),5):
			var d=master.get_pixel(x,y)-scaled.get_pixel(x,y)
			score+=d.r*d.r+d.g*d.g+d.b*d.b
			n+=3
	var rms=255.*sqrt(score/n)
	maxima[int(is_relief)]=maxf(maxima[int(is_relief)],rms)
	check(rms<=(6.5 if is_relief else 3.5),"%s RGB error %.3f"%[id,rms])

func _initialize():
	var book=Room.SHEETS.duplicate()
	var compare=OS.get_cmdline_user_args().has("--masters")
	book.merge(Land.SHEETS)
	var idx={}
	for name_ in book:
		var n=book[name_][2]
		for suffix in ["","_nr"] if book[name_][1]>0. else [""]:
			var id=name_+suffix
			var at="res://finishes/"+id+".dds"
			var stream=FileAccess.open(at,FileAccess.READ)
			if not stream:
				check(false,at)
				continue
			var size=stream.get_length()
			bytes+=size
			var start=Time.get_ticks_usec()
			var src=Image.new()
			var ok=src.load_dds_from_buffer(stream.get_buffer(size))==OK
			load_us+=Time.get_ticks_usec()-start
			stream.close()
			var k=src.get_mipmap_count()
			ok=ok and src.get_format()==Image.FORMAT_BPTC_RGBA and src.get_size()==Vector2i(n,n)
			ok=ok and (n>>k)==1 and src.get_mipmap_offset(k)+16==src.get_data_size()
			var tex=cache.image(id)
			var im=tex.get_image()
			var exact=im.get_data()==src.get_data() if OS.has_feature("bptc") else not im.is_compressed()
			var key=FileAccess.get_sha256(at)
			check(ok and exact and not idx.has(key),"%s BC7 %d px, %d levels"%[id,n,k+1])
			idx[key]=true
			if ok and compare:grade(id,im,not suffix.is_empty())
	check(idx.size()==71 and bytes<121000000,"complete and within byte budget")
	print("DDS bytes ",bytes," load ms ",load_us*.001)
	if compare:print("RGB+mips bytes ",master_bytes," load ms ",master_us*.001," worst RMS ",maxima)
	print("RESULT ",checks," checks, ",failed," failures")
	quit(1 if failed else 0)
