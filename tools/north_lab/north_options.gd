extends RefCounted
# A separate, small profile. Never put audio/video preferences in a life save.
const Route=preload("res://demo_routes.gd")
const PATH="user://north_controls.json"
const CACHE=&"north_session_controls_v1"
const AUDIO={"music":"NorthMusic","air":"NorthAir","steps":"NorthSteps","engines":"NorthEngines","voices":"NorthVoices","report":"NorthWeapons"}
const TABS=["声音","画面","操作"]
# id, name, minimum, maximum, increment, factory value, explanatory line
const PAGES=[
	[
		["master","总音量",0,100,5,100,"控制全部游戏声音。"],
		["music","配乐",0,100,5,70,"背景音乐自动轮换，调到 0 可静音。"],
		["air","自然环境",0,100,5,100,"风、潮水、鸟鸣与炉火。"],
		["steps","脚步与呼吸",0,100,5,100,"调节自己的脚步与呼吸，不改变感染者能听见的距离。"],
		["engines","车辆",0,100,5,100,"发动机和轮胎。"],
		["report","枪声",0,100,5,100,"本机枪声大小不会改变枪声传出的距离。"],
		["voices","感染者",0,100,5,100,"游荡、警觉与攻击时的叫声。"]
	],
	[
		["full","显示模式",0,1,1,0,"按 F11 也可以切换全屏。"],
		["vsync","垂直同步",0,1,1,1,"与显示器刷新同步，减少快速转身时的画面撕裂。"],
		["fps","帧率上限",0,5,1,0,"限制最高帧率。开启垂直同步时还受刷新率限制。"],
		["brightness","场景亮度",70,140,5,100,"调节街道、室内和野外的亮度。"],
		["fov","步行视野",60,86,1,71,"步行和奔跑时的视野角度。举枪瞄准保持原有倍率。"],
		["reticle","中心准星",0,1,1,1,"切换平时画面中心的白点。"]
	],
	[
		["mouse","转向灵敏度",25,200,5,100,"同时作用于步行、自由观察、坐姿与车内视角。"],
		["invert","反转上下视角",0,1,1,0,"开启后，向上移动鼠标会向下看。"],
		["help","开场按键提示",0,1,1,1,"进入场景后在屏幕上短暂显示常用按键。"]
	]]
const CAPS=[0,30,60,90,120,144]

static func factory()->Dictionary:
	var result={}
	for page in PAGES:
		for row in page:result[row[0]]=row[5]
	return result

static func validate(raw)->Dictionary:
	if typeof(raw)!=TYPE_DICTIONARY or typeof(raw.get("version")) not in [TYPE_INT,TYPE_FLOAT] or raw.get("version")!=1 or typeof(raw.get("options"))!=TYPE_DICTIONARY:return {}
	var result=factory()
	for page in PAGES:
		for row in page:
			var key=row[0]
			var n=raw.options.get(key,row[5])
			if typeof(n) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(n) or n<row[2] or n>row[3] or n!=int(n) or (int(n)-row[2])%row[4]!=0:return {}
			result[key]=int(n)
	return result

static func load_profile()->Dictionary:
	for path in [PATH,PATH+".previous"]:
		if not FileAccess.file_exists(path):continue
		var input=FileAccess.open(path,FileAccess.READ)
		if not input or input.get_length()>16384:continue
		var doc=JSON.new()
		if doc.parse(input.get_as_text())!=OK:continue
		var result=validate(doc.data)
		if not result.is_empty():return result
	var def=factory()
	if DisplayServer.get_name()!="headless":
		def.full=int(is_full())
		def.vsync=int(DisplayServer.window_get_vsync_mode()!=DisplayServer.VSYNC_DISABLED)
	return def

static func is_full():
	return DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN,DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]

static func channel(bus:String)->int:
	var idx=AudioServer.get_bus_index(bus)
	if idx<0:
		AudioServer.add_bus()
		idx=AudioServer.bus_count-1
		AudioServer.set_bus_name(idx,bus)
		AudioServer.set_bus_send(idx,"Master")
	return idx

static func mix(data):
	for k in ["master"]+AUDIO.keys():
		var bus=0 if k=="master" else channel(AUDIO[k])
		AudioServer.set_bus_volume_db(bus,linear_to_db(maxf(.0001,data[k]*.01)))
		AudioServer.set_bus_mute(bus,data[k]==0)

static func apply(data,g=null):
	mix(data)
	if DisplayServer.get_name()!="headless":
		if bool(data.full)!=is_full():
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if data.full else DisplayServer.WINDOW_MODE_WINDOWED)
		if bool(data.vsync)!=(DisplayServer.window_get_vsync_mode()!=DisplayServer.VSYNC_DISABLED):
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if data.vsync else DisplayServer.VSYNC_DISABLED)
		if Engine.max_fps!=CAPS[data.fps]:Engine.max_fps=CAPS[data.fps]
	if g:
		g.pref=data.duplicate()
		if g.zone.env:
			g.zone.env.adjustment_enabled=data.brightness!=100
			g.zone.env.adjustment_brightness=data.brightness*.01

static func start(g=null):
	if not Engine.has_meta(CACHE):Engine.set_meta(CACHE,load_profile())
	var data=Engine.get_meta(CACHE)
	apply(data,g)
	return data.duplicate()

static func save(data)->bool:
	var obj={"version":1,"options":data}
	var checked=validate(obj)
	if checked.is_empty():return false
	if not Route.write_progress(PATH,JSON.stringify(obj),false):return false
	Engine.set_meta(CACHE,checked)
	return true

static func fullscreen(g=null):
	var data=Engine.get_meta(CACHE).duplicate() if Engine.has_meta(CACHE) else load_profile()
	data.full=0 if is_full() else 1
	Engine.set_meta(CACHE,data)
	apply(data,g)

static func description(row,value):
	match row[0]:
		"fps":return "不限" if value==0 else str(CAPS[value])
		"full":return "全屏" if value else "窗口"
		"fov":return str(value)+"°"
	if row[3]==1:return "开启" if value else "关闭"
	return str(value)+"%"
