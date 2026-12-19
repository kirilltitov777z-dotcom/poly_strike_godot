extends Node
# Procedural 8-bit PCM samples generated at runtime. No audio files.

const MIX = 22050
var samples = {}
var players = []

func init():
	samples["shot"] = noise(0.16, 3.0)
	samples["awp"] = noise(0.34, 2.2)
	samples["hit"] = tone(0.07, 900)
	samples["head"] = tone(0.10, 1500)
	samples["hurt"] = noise(0.18, 4.0)
	samples["kill"] = tone(0.18, 620)
	samples["jump"] = tone(0.06, 380)
	samples["reload"] = noise(0.10, 6.0)
	samples["reload_end"] = tone(0.07, 700)
	samples["wood"] = noise(0.09, 8.0)
	samples["plant"] = tone(0.25, 880)
	samples["boom"] = noise(0.9, 1.2)

func noise(dur, decay):
	var n = int(dur * MIX)
	var data = PoolByteArray()
	data.resize(n)
	for i in range(n):
		var v = (randf() * 2.0 - 1.0) * pow(1.0 - float(i) / float(n), decay)
		data[i] = int(128 + clamp(v, -1.0, 1.0) * 110)
	return data

func tone(dur, freq):
	var n = int(dur * MIX)
	var data = PoolByteArray()
	data.resize(n)
	for i in range(n):
		var v = sin(TAU * freq * float(i) / float(MIX)) * pow(1.0 - float(i) / float(n), 2.0)
		data[i] = int(128 + clamp(v, -1.0, 1.0) * 110)
	return data

func play(name):
	if not samples.has(name):
		return
	var s = AudioStreamSample.new()
	s.data = samples[name]
	s.format = AudioStreamSample.FORMAT_8_BITS
	s.mix_rate = MIX
	s.stereo = false
	var p = AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = -8.0
	add_child(p)
	p.play()
	players.append([p, 1.6])

func _process(delta):
	var i = 0
	while i < players.size():
		players[i][1] -= delta
		if players[i][1] <= 0.0:
			players[i][0].queue_free()
			players.remove(i)
		else:
			i += 1
