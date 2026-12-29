extends RefCounted

# Shared text for the overlay, the paper map and paint on the buildings.
# These unmodified variable faces use the SIL Open Font License, see art/.
const BODY=13
const TITLE=22
const FIELD=80
const HAN="res://art/NotoSansSC-Variable.ttf"
const LATIN="res://art/RobotoCondensed-Variable.ttf"
const WEIGHT=0x77676874
static var _files={}
static var _faces={}

static func _file(path:String,world:bool) -> FontFile:
	# A sign needs a mip chain at oblique angles. Keep that cache separate
	# so the UI doesn't duplicate large Han glyph atlases at every scale.
	var key=path+("/sign" if world else "/ui")
	if not _files.has(key):
		var f=FontFile.new()
		f.data=FileAccess.get_file_as_bytes(path)
		f.antialiasing=TextServer.FONT_ANTIALIASING_GRAY
		f.hinting=TextServer.HINTING_NONE if world else TextServer.HINTING_LIGHT
		f.subpixel_positioning=TextServer.SUBPIXEL_POSITIONING_DISABLED if world else TextServer.SUBPIXEL_POSITIONING_AUTO
		f.generate_mipmaps=world
		f.allow_system_fallback=false
		_files[key]=f
	return _files[key]

static func _weight(file:String,weight:int,world:bool) -> FontVariation:
	var f=FontVariation.new()
	f.base_font=_file(file,world)
	f.variation_opentype={WEIGHT:weight}
	return f

static func face(px:int=BODY,world:=false) -> FontVariation:
	var k=2 if world else int(px>=20)
	if not _faces.has(k):
		var han=_weight(HAN,[500,585,670][k],world)
		var latin=_weight(LATIN,[535,601,670][k],world)
		latin.fallbacks=[han]
		if world:
			latin.spacing_glyph=2
		_faces[k]=latin
	return _faces[k]

static func size_for(px:int) -> int:
	if px==12:return BODY
	if px==24:return TITLE
	return px

static func print_line(c:CanvasItem,word:String,at:Vector2,px:int,tint:Color,width:float=-1.,align:=HORIZONTAL_ALIGNMENT_LEFT):
	var sz=size_for(px)
	var font=face(sz)
	# Use the same advances for measuring and drawing. In narrow columns
	# reduce a caption by a point before losing its final character.
	if width>0 and font.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>width:
		sz=maxi(11,sz-1)
	c.draw_string(font,at,word,align,width,sz,tint)

static func sign(lab:Label3D,word:String,em:float):
	lab.font=face(FIELD,true)
	lab.text=word
	lab.font_size=FIELD
	lab.outline_size=0
	lab.pixel_size=em/FIELD
	lab.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	lab.shaded=true
	lab.alpha_cut=Label3D.ALPHA_CUT_OPAQUE_PREPASS
	lab.alpha_scissor_threshold=.43
	lab.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func preview_resolution(win:Window,logical:Vector2) -> Vector2i:
	# Same framed area in canvas units. At 4K this provides 2.81x as many
	# samples in each direction without changing the camera or the rig.
	var f=clampf(minf(win.size.x/1366.,win.size.y/768.),1.,3.)
	return Vector2i((logical*f).round())
