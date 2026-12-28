extends RefCounted

## Original short synthesized UI sounds; no third-party audio dependency.
const SAMPLE_RATE: int = 22050


static func pickup_sound() -> AudioStreamWAV:
	return _chime([523.25, 783.99], 0.075)


static func checkout_sound() -> AudioStreamWAV:
	return _chime([523.25, 659.25, 783.99, 1046.50], 0.13)


static func denied_sound() -> AudioStreamWAV:
	return _chime([220.0, 174.61], 0.09)


static func _chime(notes: Array[float], seconds_per_note: float) -> AudioStreamWAV:
	var note_samples: int = maxi(1, roundi(seconds_per_note * SAMPLE_RATE))
	var total_samples: int = note_samples * notes.size()
	var data := PackedByteArray()
	data.resize(total_samples * 2)
	for i in range(total_samples):
		var note: int = mini(notes.size() - 1, floori(float(i) / float(note_samples)))
		var t: float = float(i % note_samples) / float(SAMPLE_RATE)
		var attack: float = minf(1.0, t / 0.007)
		var release: float = clampf((seconds_per_note - t) / 0.035, 0.0, 1.0)
		var fundamental: float = sin(TAU * notes[note] * t)
		var overtone: float = 0.20 * sin(TAU * notes[note] * 2.0 * t)
		var sample: float = (fundamental + overtone) * attack * release * 0.23
		data.encode_s16(i * 2, roundi(clampf(sample, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = data
	return stream
