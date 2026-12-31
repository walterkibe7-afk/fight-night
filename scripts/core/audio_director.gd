extends Node
## Central audio: crossfading music loops, pooled sound effects and announcer VO.

const MUSIC_DIR := "res://assets/audio/music/"
const SFX_DIR := "res://assets/audio/sfx/"
const VOICE_DIR := "res://assets/audio/voice/"
const MUSIC_VOLUME := -8.0
const MUSIC_DUCKED := -19.0
const SFX_POOL_SIZE := 16

var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _active_music: AudioStreamPlayer
var _music_track := ""
var _music_cache: Dictionary = {}
var _sfx_cache: Dictionary = {}
var _voice_cache: Dictionary = {}
var _sfx_pool: Array[AudioStreamPlayer] = []
var _next_sfx := 0
var _voice_player: AudioStreamPlayer
var _last_voice := ""
var _muted := false
var _ducked := false
var _tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music_a = _make_player("MusicA")
	_music_b = _make_player("MusicB")
	_active_music = _music_a
	for i in SFX_POOL_SIZE:
		var p := _make_player("Sfx%02d" % i)
		_sfx_pool.append(p)
	_voice_player = _make_player("Voice")
	_music_a.finished.connect(_on_music_finished.bind(_music_a))
	_music_b.finished.connect(_on_music_finished.bind(_music_b))


func _make_player(node_name: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.name = node_name
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(p)
	return p


func _load_stream(path: String) -> AudioStream:
	if ResourceLoader.exists(path):
		return load(path) as AudioStream
	return null


func play_music(track: String) -> void:
	if track == _music_track and _active_music.playing:
		return
	_music_track = track
	if not _music_cache.has(track):
		_music_cache[track] = _load_stream(MUSIC_DIR + track + ".wav")
	var stream: AudioStream = _music_cache.get(track)
	if stream == null:
		return
	var incoming: AudioStreamPlayer = _music_b if _active_music == _music_a else _music_a
	var outgoing := _active_music
	incoming.stream = stream
	incoming.volume_db = -32.0
	incoming.play()
	_active_music = incoming
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	var target := MUSIC_VOLUME - (12.0 if _ducked else 0.0)
	_tween.tween_property(incoming, "volume_db", target, 0.9).set_trans(Tween.TRANS_SINE)
	if outgoing.playing:
		_tween.tween_property(outgoing, "volume_db", -40.0, 0.9).set_trans(Tween.TRANS_SINE)
		_tween.chain().tween_callback(outgoing.stop)


func _on_music_finished(player: AudioStreamPlayer) -> void:
	if player == _active_music and _music_track != "":
		player.play()


func stop_music() -> void:
	_music_track = ""
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	for p in [_music_a, _music_b]:
		if p.playing:
			_tween.tween_property(p, "volume_db", -40.0, 0.4)
	_tween.chain().tween_callback(func():
		_music_a.stop()
		_music_b.stop())


func set_ducked(ducked: bool) -> void:
	_ducked = ducked
	if _active_music.playing:
		var target := MUSIC_VOLUME - (12.0 if ducked else 0.0)
		var tw := create_tween()
		tw.tween_property(_active_music, "volume_db", target, 0.25)


func play_sfx(sfx_name: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if _muted:
		return
	if not _sfx_cache.has(sfx_name):
		_sfx_cache[sfx_name] = _load_stream(SFX_DIR + sfx_name + ".wav")
	var stream: AudioStream = _sfx_cache.get(sfx_name)
	if stream == null:
		return
	var player: AudioStreamPlayer = null
	for i in SFX_POOL_SIZE:
		var idx := (_next_sfx + i) % SFX_POOL_SIZE
		if not _sfx_pool[idx].playing:
			player = _sfx_pool[idx]
			_next_sfx = (idx + 1) % SFX_POOL_SIZE
			break
	if player == null:
		player = _sfx_pool[_next_sfx]
		_next_sfx = (_next_sfx + 1) % SFX_POOL_SIZE
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.play()


func play_voice(voice_name: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if _muted or voice_name == "":
		return
	if not _voice_cache.has(voice_name):
		_voice_cache[voice_name] = _load_stream(VOICE_DIR + voice_name + ".wav")
	var stream: AudioStream = _voice_cache.get(voice_name)
	if stream == null:
		return
	_voice_player.stop()
	_voice_player.stream = stream
	_voice_player.volume_db = volume_db
	_voice_player.pitch_scale = pitch
	_voice_player.play()
	_last_voice = voice_name


func toggle_mute() -> bool:
	_muted = not _muted
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), _muted)
	return _muted


func is_muted() -> bool:
	return _muted
