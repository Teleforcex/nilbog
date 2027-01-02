class_name Sound
extends Node
## Plays the made sounds; customers talk in grumbles at their own pitch.

const NAMES := ["pick", "drop", "throw", "thud", "hop", "bell", "coin", "good", "bad", "paper", "curse", "honk", "clang", "zap", "splosh", "hit", "slam", "swish", "gore", "voice0", "voice1", "voice2", "voice3"]
var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _music := AudioStreamPlayer.new()
var _in_passing := false                # one line, not a page
var _teller := AudioStreamPlayer.new()   # reads the night pages
var _song := ""
const NIGHTS := ["slow", "night", "fast", "beat", "iron"]   # a raid plays them one after the other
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

## The game asks for "night" in a raid and "home" between; the player may have it otherwise, see choose().
func song(what: String) -> void:
	if what == _song:
		return
	_song = what
	if _mode == "one":      # he likes this one
		if not _music.playing:
			_start(PIECES[_at])
	elif what == "night":   # a raid has five, one after the other
		_start(NIGHTS[_turn % NIGHTS.size()] if _mode == "all" else _other())
	else:
		_start(what)

func _start(what: String) -> void:
	_at = PIECES.find(what)
	_music.stream = load("res://sounds/%s.wav" % what)
	_music.play()

func _other() -> String:
	var rest := PIECES.filter(func(p: String) -> bool: return PIECES.find(p) != _at)
	return rest.pick_random()

## One piece is over.
func _next_song() -> void:
	if _mode == "one":
		_start(PIECES[_at])
	elif _mode == "mix":
		_start(_other())
	elif _song == "night":
		_turn += 1
		_start(NIGHTS[_turn % NIGHTS.size()])
	else:
		_start(_song)

## Which of them begins tonight.
func first(n: int) -> void:
	_turn = n

const PIECES := ["home", "slow", "night", "fast", "beat", "iron"]
const TITLES := ["The hearth", "Slow and heavy", "Torchlight", "Boots on the stairs", "Feet in the gravel", "Iron and teeth"]
const MODES := {"all": "One after another", "one": "Repeat this one", "mix": "Shuffle"}
var _mode := "all"
var _at := 0

func choose(mode: String, piece: int) -> void:
	var was := _mode
	_mode = mode if MODES.has(mode) else "all"
	if _mode == "one" and (was != "one" or _at != piece) and piece != _at:
		_start(PIECES[clampi(piece, 0, PIECES.size() - 1)])

func skip() -> void:
	_start(PIECES[(_at + 1) % PIECES.size()])
	if PIECES[_at] in NIGHTS:
		_turn = NIGHTS.find(PIECES[_at])

func at() -> int:
	return _at

func title() -> String:
	return TITLES[_at]

## Reads a page aloud, if there is a reading of it. The music steps back meanwhile.
func tell(page: String) -> void:
	hush()
	_in_passing = false
	var file := "res://voices/%s.ogg" % page
	if ResourceLoader.exists(file):
		_teller.stream = load(file)
		_teller.play()

func hush() -> void:
	_teller.stop()

func telling() -> bool:
	return _teller.playing

## One line in the real voice of whoever says it, if there is a recording; else a mumble. How long it takes.
func speak(text: String, pitch: float, cast := "") -> float:
	if telling() and not _in_passing:
		return 0.0   # a page is being read
	var file := said(cast, text)
	if cast != "" and ResourceLoader.exists(file):
		tell(file.get_file().get_basename())
		_in_passing = true
		return _teller.stream.get_length()
	_left = clampi(text.length() / 5, 3, 22)
	_pitch = pitch
	return 0.0

static func said(cast: String, text: String) -> String:
	return "res://voices/s_%s.ogg" % (cast + "|" + text).md5_text().left(12)

func _process(delta: float) -> void:
	_music.volume_db = move_toward(_music.volume_db, 0.0 if not telling() else -4.0 if _in_passing else -9.0, delta * 20.0)
	_wait -= delta
	if _left > 0 and _wait <= 0.0:
		_left -= 1
		_wait = randf_range(0.08, 0.14)
		play("voice%d" % (randi() % 4), _pitch * randf_range(0.85, 1.2))
