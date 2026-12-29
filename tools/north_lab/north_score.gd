extends RefCounted

# Keep file order stable and load once. The mixer handles each transition,
# even while gameplay is paused or no physics tick runs at the boundary.
const TRACKS=[
	"res://sfx/score.switchyard.ogg",
	"res://sfx/score.hollowing.ogg",
	"res://sfx/score.thaw.ogg",
	"res://art/score.wav"
]

static func playlist(paths:=TRACKS)->AudioStreamPlaylist:
	var list=AudioStreamPlaylist.new()
	list.shuffle=false
	list.loop=true
	list.fade_time=0.0
	list.stream_count=0
	for path in paths:
		if not FileAccess.file_exists(path):continue
		var song:AudioStream
		if path.ends_with(".ogg"):
			var ogg=AudioStreamOggVorbis.load_from_file(path)
			if ogg:ogg.loop=false
			song=ogg
		elif path.ends_with(".wav"):
			var wav=AudioStreamWAV.load_from_file(path)
			if wav:
				wav.loop_mode=AudioStreamWAV.LOOP_DISABLED
				soften_loop_edges(wav)
			song=wav
		if song==null or song.get_length()<=0.:continue
		var index=list.stream_count
		list.stream_count=index+1
		list.set_list_stream(index,song)
	return list if list.stream_count>0 else null

# The original ambience was cut for looping and starts mid-waveform.
# Ramp only the decoded copy. Never edit the file in the asset library.
static func soften_loop_edges(wav:AudioStreamWAV):
	if wav.format!=AudioStreamWAV.FORMAT_16_BITS:return
	var pcm=wav.data
	var channels=2 if wav.stereo else 1
	var frames=mini(wav.mix_rate,pcm.size()/(4*channels))
	if frames<2:return
	for i in frames:
		var gain=smoothstep(0.,frames-1.,i)
		for c in channels:
			var head=2*(i*channels+c)
			var tail=pcm.size()-2*((i+1)*channels-c)
			pcm.encode_s16(head,roundi(pcm.decode_s16(head)*gain))
			pcm.encode_s16(tail,roundi(pcm.decode_s16(tail)*gain))
	wav.data=pcm
