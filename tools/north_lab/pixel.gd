extends RefCounted
# Raw font data lives beside the other review assets, outside Godot's import cache.
const FILE = "res://art/fusion-pixel-12px-monospaced-zh_hans.ttf"
const BODY = 12
const TITLE = 24
static var _font: FontFile

static func face() -> FontFile:
	if _font == null:
		_font = FontFile.new()
		_font.data = FileAccess.get_file_as_bytes(FILE)
		_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		_font.hinting = TextServer.HINTING_NONE
		_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		_font.oversampling = 1.0
		_font.generate_mipmaps = false
		_font.multichannel_signed_distance_field = false
	return _font
