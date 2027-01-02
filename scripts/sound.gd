class_name Sound
extends Node
## Plays the made sounds; customers talk in grumbles at their own pitch.

const NAMES := ["pick", "drop", "throw", "thud", "hop", "bell", "coin", "good", "bad", "paper", "curse", "honk", "clang", "zap", "splosh", "hit", "slam", "swish", "gore", "voice0", "voice1", "voice2", "voice3"]
var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _music := AudioStreamPlayer.new()
var _teller := AudioStreamPlayer.new()   # reads the night pages
var _song := ""
const NIGHTS := ["slow", "night", "fast"]   # slow, middling, fast
var _turn := 0
var _left := 0
var _pitch := 1.0
var _wait := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in ["Music", "Sound", "Voice"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	for n in NAMES:
		_streams[n] = load("res://sounds/%s.wav" % n)
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.bus = "Sound"
		add_child(p)
		_players.append(p)
	_music.bus = "Music"
	add_child(_music)
	_music.finished.connect(_next_song)
	_teller.bus = "Voice"
	add_child(_teller)

func volume(bus: String, amount: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(amount, 0.0001)))

func play(what: String, pitch := 1.0) -> void:
	for p in _players:
		if not p.playing:
			p.stream = _streams[what]
			p.pitch_scale = pitch * randf_range(0.95, 1.05)
			p.play()
			return

func song(what: String) -> void:
	if what == _song:
		return
	_song = what
	if what == "night":   # a raid has three, one after the other
		_start(NIGHTS[_turn % NIGHTS.size()])
		return
	var s: AudioStreamWAV = load("res://sounds/%s.wav" % what)
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = int(s.get_length() * s.mix_rate)
	_music.stream = s
	_music.play()

func _start(what: String) -> void:
	_music.stream = load("res://sounds/%s.wav" % what)
	_music.play()

func _next_song() -> void:
	if _song == "night":
		_turn += 1
		_start(NIGHTS[_turn % NIGHTS.size()])

## Which of the three begins tonight.
func first(n: int) -> void:
	_turn = n

## Reads a page aloud, if there is a reading of it. The music steps back meanwhile.
func tell(page: String) -> void:
	hush()
	var file := "res://voices/%s.ogg" % page
	if ResourceLoader.exists(file):
		_teller.stream = load(file)
		_teller.play()

func hush() -> void:
	_teller.stop()

func telling() -> bool:
	return _teller.playing

func speak(text: String, pitch: float) -> void:
	if telling():
		return   # a real voice is enough
	_left = clampi(text.length() / 5, 3, 22)
	_pitch = pitch

func _process(delta: float) -> void:
	_music.volume_db = move_toward(_music.volume_db, -9.0 if telling() else 0.0, delta * 20.0)
	_wait -= delta
	if _left > 0 and _wait <= 0.0:
		_left -= 1
		_wait = randf_range(0.08, 0.14)
		play("voice%d" % (randi() % 4), _pitch * randf_range(0.85, 1.2))
