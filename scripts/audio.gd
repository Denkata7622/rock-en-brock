extends Node


const RATE := 22050

var _players := {}
var _music: AudioStreamPlayer

# creates all the sound effects when the game starts up
func _ready() -> void:
	_make("push", 150.0, 0.07, 0.30, "square")
	_make("kick", 90.0, 0.12, 0.35, "square")
	_make("hit", 320.0, 0.09, 0.30, "square")
	_make("hurt", 220.0, 0.16, 0.35, "saw")
	_make("die", 70.0, 0.28, 0.40, "saw")
	_make("key", 880.0, 0.12, 0.25, "sine")
	_make("door", 440.0, 0.18, 0.30, "sine")
	_make("forbidden", 55.0, 0.55, 0.50, "saw")
	_make("clear", 660.0, 0.22, 0.30, "sine")
	_make("break", 110.0, 0.14, 0.40, "square")
	_load_music()

# plays a sound by its name if it exists in our dictionery
func play(sound: String) -> void:
	if _players.has(sound):
		_players[sound].play()

# builds an AudioStreamPlayer and saves it so we can trigger it anytime
func _make(sound: String, freq: float, dur: float, vol: float, wave: String) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = _tone(freq, dur, vol, wave)
	player.volume_db = -8.0
	add_child(player)
	_players[sound] = player

# generates raw audio bytes for square, saw or sine waves 
func _tone(freq: float, dur: float, vol: float, wave: String) -> AudioStreamWAV:
	var count := int(RATE * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / float(RATE)
		var v := sin(TAU * freq * t)
		if wave == "square":
			v = 1.0 if v > 0.0 else -1.0
		elif wave == "saw":
			v = 2.0 * (t * freq - floor(t * freq + 0.5))
			# fade the volume out smoothly at the end
		var fade := 1.0 - float(i) / float(count)
		v *= vol * fade * fade
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = data
	return stream

# checks the audio folder for a music track and starts it
func _load_music() -> void:
	for ext in [".ogg", ".mp3", ".wav"]:
		var path: String = "res://assets/audio/main" + str(ext)
		if not ResourceLoader.exists(path):
			continue
		_music = AudioStreamPlayer.new()
		_music.stream = load(path)
		if _music.stream.has_method("set_loop"):
			_music.stream.set_loop(true)
		_music.volume_db = -10.0
		add_child(_music)
		_music.play()
		return
