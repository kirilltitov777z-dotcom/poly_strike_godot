extends Node
# Procedural 8-bit PCM sounds generated once at startup. No audio files.
# Sounds are pre-built AudioStreamSample objects and played through a fixed pool.

const MIX = 22050
const POOL = 14
var streams = {}
var pool = []
var next_player = 0
var ready_done = false

func init():
	if ready_done:
		return
	ready_done = true
	streams["shot"] = noise(0.10, 3.2)
	streams["usp"] = noise(0.07, 3.0)
	streams["deagle"] = noise(0.18, 2.4)
	streams["mp5"] = noise(0.08, 3.2)
	streams["awp"] = noise(0.32, 2.0)
	streams["knife"] = tone(0.07, 520)
	streams["hit"] = tone(0.06, 1200)
	streams["head"] = tone(0.12, 1900)
	streams["hurt"] = noise(0.18, 4.0)
	streams["kill"] = tone(0.20, 700)
	streams["jump"] = tone(0.05, 380)
	streams["land"] = noise(0.06, 6.0)
	streams["reload"] = noise(0.09, 6.0)
	streams["reload_end"] = tone(0.07, 640)
	streams["empty"] = tone(0.04, 220)
	streams["wood"] = noise(0.10, 7.0)
	streams["plant"] = tone(0.25, 880)
	streams["defuse"] = tone(0.18, 520)
	streams["buy"] = tone(0.09, 1040)
	streams["boom"] = noise(0.9, 1.1)
	streams["win"] = tone(0.35, 880)
	streams["lose"] = tone(0.35, 220)
	for i in range(POOL):
		var p = AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		pool.append(p)

func noise(dur, decay):
	var n = int(dur * MIX)
	var data = PoolByteArray()
	data.resize(n)
	for i in range(n):
		var v = (randf() * 2.0 - 1.0) * pow(1.0 - float(i) / float(n), decay)
		data[i] = int(128 + clamp(v, -1.0, 1.0) * 110)
	var s = AudioStreamSample.new()
	s.data = data
	s.format = AudioStreamSample.FORMAT_8_BITS
	s.mix_rate = MIX
	s.stereo = false
	return s

func tone(dur, freq):
	var n = int(dur * MIX)
	var data = PoolByteArray()
	data.resize(n)
	for i in range(n):
		var v = sin(TAU * freq * float(i) / float(MIX)) * pow(1.0 - float(i) / float(n), 2.0)
		data[i] = int(128 + clamp(v, -1.0, 1.0) * 110)
	var s = AudioStreamSample.new()
	s.data = data
	s.format = AudioStreamSample.FORMAT_8_BITS
	s.mix_rate = MIX
	s.stereo = false
	return s

func play(name, vol_db = -6.0):
	if not ready_done:
		init()
	if not streams.has(name) or pool.size() == 0:
		return
	var p = pool[next_player]
	next_player = (next_player + 1) % pool.size()
	p.stream = streams[name]
	p.volume_db = vol_db
	p.play()
