extends RefCounted

# Short noise transients above a low bed, with different decay per ember.
static func make_loop():
	var stream=AudioStreamWAV.new()
	stream.mix_rate=16000
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
	stream.loop_end=stream.mix_rate*5
	var samples=PackedByteArray()
	samples.resize(stream.loop_end*2)
	var rng=RandomNumberGenerator.new()
	rng.seed=1975
	var low=0.
	var mid=0.
	var pulse=0.
	var decay=0.
	for i in stream.loop_end:
		var n=rng.randf_range(-1.,1.)
		low=lerpf(low,n,.022)
		mid=lerpf(mid,n,.42)
		if rng.randf()<.00094:
			pulse=rng.randf_range(.07,.66)
			decay=rng.randf_range(.97,.996)
		pulse*=decay
		var fade=minf(1.,minf(i,stream.loop_end-1-i)/320.)
		var wave=low*.61+mid*.021+(mid-low)*pulse
		samples.encode_s16(i*2,roundi(clampf(wave,-1.,1.)*fade*32760.))
	stream.data=samples
	return stream
