extends RefCounted
# Portable packed array cache, no resources or executable script objects.
# The separate light fields still validate topology. In the editor, even
# one changed source file disables stale builds until the next bake.
const FILE="res://art/workbench_"
const AUTHORS=["field_mesh","hangar_mesh","cold_form","forge_form","eagle_shell","stock_lines",
	"side_shell","supply_rack","timber_stock","stamped_arm","western_arm","compact_arm",
	"closed_arm","field_arm","marsh_arm","bench_rest","armorer_mesh","arsenal_book","quiet_parts",
	"tool_marks","case_billet","case_horizon"]
const VERSION=2
const Cast=preload("res://case_horizon.gd")
var sections={}
var enabled=true
var signature=""
static func source():
	var check=HashingContext.new()
	check.start(HashingContext.HASH_SHA256)
	for name in AUTHORS:
		var address="res://"+name+".gd"
		if not FileAccess.file_exists(address):return ""
		var text=FileAccess.get_file_as_string(address).replace("\r\n","\n")
		check.update(text.to_utf8_buffer())
	return check.finish().hex_encode()

static func key(id):
	if id.begins_with("quiet_") or id=="patch_case":return "kit"
	if id.begins_with("m_") or id.ends_with("_mag") or id=="mag9":return "magazines"
	if id.begins_with("carton_") or id.ends_with("_box") or id in ["ammo9","bird12","buck12","slug12"]:return "cartons"
	var book=preload("res://arsenal_book.gd")
	if id in ["pistol","eagle"] or (id in book.GUNS and book.hand(id)):return "sidearms"
	var index=book.GUNS.keys().find(id)
	return "long"+str(clampi((index-15)/13,0,4))

static func path_for(section):
	return FILE+section+".txt"

static func describe(ob,id):
	var print_data=FileAccess.get_file_as_string(Cast.path_for(id)).strip_edges()
	var record=JSON.parse_string(print_data)
	var rows=[]
	var body=ob.get_children()
	assert(record and record.sha==Cast.seal(body))
	for i in body.size():
		var m=body[i]
		assert(m is MeshInstance3D and m.get_child_count()==0 and m.transform==Transform3D.IDENTITY)
		assert(m.mesh.get_surface_count()==1)
		var a=Cast.seam(m.mesh.surface_get_arrays(0),record.parts[i])
		# UV data is already stored in the external plate. Don't duplicate it.
		a[Mesh.ARRAY_CUSTOM0]=null
		rows.append([String(m.name),a,m.get_active_material(0).resource_name=="LappedMetal"])
	return [print_data.sha256_text(),rows]

static func store(items):
	var sha=source()
	if not sha:return false
	for section in items:
		var data=var_to_bytes(items[section])
		var encoded=Marshalls.raw_to_base64(data.compress(FileAccess.COMPRESSION_ZSTD))
		var f=FileAccess.open(path_for(section),FileAccess.WRITE)
		if not f:return false
		f.store_string("%d\n%s\n%d\n%s\n"%[VERSION,sha,data.size(),encoded])
		f.close()
		print("BILLET ",section," ",items[section].size()," ",data.size()," ",encoded.length())
	return true

func open(section):
	var path=path_for(section)
	if not FileAccess.file_exists(path):return {}
	var lines=FileAccess.get_file_as_string(path).split("\n",false,4)
	if lines.size()<4 or int(lines[0])!=VERSION:return {}
	if not signature:signature=source()
	if signature and lines[1]!=signature:
		enabled=false
		return {}
	var size=int(lines[2])
	if size<1 or size>67108864:return {}
	var bytes=Marshalls.base64_to_raw(lines[3]).decompress(size,FileAccess.COMPRESSION_ZSTD)
	if bytes.size()!=size:return {}
	var data=bytes_to_var(bytes)
	return data if data is Dictionary else {}

func fetch(id,workshop):
	if not enabled:return false
	var name=key(id)
	if not name in sections:sections[name]=open(name)
	if not id in sections[name]:return false
	var data=sections[name][id]
	sections[name].erase(id)
	var path=Cast.path_for(id)
	if not FileAccess.file_exists(path):return false
	var sheet=FileAccess.get_file_as_string(path).strip_edges()
	if sheet.sha256_text()!=data[0]:return false
	var record=JSON.parse_string(sheet)
	if not record or record.version!=Cast.VERSION or data[1].size()!=record.parts.size():return false
	var visibility=Cast.light_field(record,id)
	var finishes={}
	workshop.node=Node3D.new()
	for i in data[1].size():
		var row=data[1][i]
		var m=MeshInstance3D.new()
		m.name=row[0]
		var a=row[1]
		var part=record.parts[i]
		a[Mesh.ARRAY_CUSTOM0]=Cast.unpack(part.uv).to_float32_array()
		m.mesh=Cast.surface(a,part,row[0],workshop.cloth)
		if not row[2] in finishes:
			var coat=(workshop.polished_finish if row[2] else workshop.blueing).duplicate()
			coat.set_shader_parameter("cavities",visibility)
			finishes[row[2]]=coat
		m.material_override=finishes[row[2]]
		workshop.node.add_child(m)
		m.owner=workshop.node
	return true
