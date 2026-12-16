extends Node
# Pure-GDScript polyphonic cosmic crystal SFX player for AstraRegent.
# Loads raw 16-bit PCM WAV files directly from res://astra_regent/sfx/*.wav.

var _cache: Dictionary = {}
var _players: Array = []
var _next_voice := 0
const MAX_VOICES := 8
var _wind: AudioStreamPlayer
var _wind_fade: Tween

func _ready() -> void:
	_wind = AudioStreamPlayer.new()
	_wind.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
	add_child(_wind)
	for i in range(MAX_VOICES):
		var p := AudioStreamPlayer.new()
		p.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
		add_child(p)
		_players.append(p)

func _get_setting(key: String, def_val: Variant) -> Variant:
	var root := get_tree().root
	if root and root.has_meta("astra_regent_settings"):
		var d = root.get_meta("astra_regent_settings")
		if typeof(d) == TYPE_DICTIONARY and d.has(key):
			return d[key]
	return def_val

func stop_all() -> void:
	end_wind(0.0)
	for voice in _players:
		voice.stop()

func begin_wind() -> void:
	end_wind(0.0)
	if not bool(_get_setting("enable_sfx", true)):
		return
	_wind.stream = _load_wav("res://astra_regent/sfx/battle_seven_wind.wav")
	if _wind.stream != null:
		# Allow the slow pressure swell to carry through the game's short damage transients.
		_wind.volume_db = linear_to_db(clampf(float(_get_setting("sfx_volume",85))/100.0, 0.05, 1.5)) + 6.0 + float(get_meta("astra_party_db", 0.0))
		_wind.play()

func end_wind(seconds: float = 0.14) -> void:
	if not is_instance_valid(_wind) or not _wind.playing:
		return
	if _wind_fade != null and _wind_fade.is_valid():
		if seconds > 0.0:
			return
		_wind_fade.kill()
	if seconds <= 0.0 or not is_inside_tree():
		_wind.stop()
	else:
		_wind_fade = create_tween()
		_wind_fade.tween_property(_wind, "volume_db", -64.0, seconds)
		_wind_fade.tween_callback(_wind.stop)

func play(sfx_name: String, db_offset: float = -4.0, pitch_jitter: float = 0.04, pitch: float = 1.0) -> void:
	if not bool(_get_setting("enable_sfx", true)):
		return
	var stream := _load_wav("res://astra_regent/sfx/" + sfx_name + ".wav")
	if stream == null:
		return
	if _players.is_empty():
		return
	var idx := _next_voice
	var active := 0
	var found := false
	for i in range(_players.size()):
		var p: AudioStreamPlayer = _players[(_next_voice + i) % _players.size()]
		if p.playing:
			active += 1
		elif not found:
			idx = (_next_voice + i) % _players.size()
			found = true
	var chosen: AudioStreamPlayer = _players[idx]
	_next_voice = (idx + 1) % _players.size()
	if sfx_name.begins_with("battle_"):
		db_offset -= minf(6.0, maxf(0.0, float(active - 1) * 1.6))
	var vol_pct := float(_get_setting("sfx_volume", 85))
	var vol_lin := clampf(vol_pct / 100.0, 0.05, 1.5)
	chosen.stream = stream
	chosen.volume_db = linear_to_db(vol_lin) + db_offset + float(get_meta("astra_party_db", 0.0))
	chosen.pitch_scale = pitch * (1.0 + randf_range(-pitch_jitter, pitch_jitter))
	chosen.play()

func _load_wav(path: String) -> AudioStreamWAV:
	if _cache.has(path):
		return _cache[path]
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var bytes := f.get_buffer(f.get_length())
	f.close()
	if bytes.size() < 44:
		return null
	if bytes.slice(0, 4).get_string_from_ascii() != "RIFF":
		return null
	var channels := bytes.decode_u16(22)
	var sample_rate := bytes.decode_u32(24)
	var bits := bytes.decode_u16(34)
	# Locate 'data' chunk robustly
	var pos := 12
	var data_offset := 44
	var data_size := bytes.size() - 44
	while pos + 8 <= bytes.size():
		var cid := bytes.slice(pos, pos + 4).get_string_from_ascii()
		var csz := bytes.decode_u32(pos + 4)
		if cid == "data":
			data_offset = pos + 8
			data_size = mini(csz, bytes.size() - data_offset)
			break
		pos += 8 + csz + (csz & 1)
	var wav := AudioStreamWAV.new()
	wav.data = bytes.slice(data_offset, data_offset + data_size)
	wav.mix_rate = sample_rate
	wav.stereo = (channels == 2)
	wav.format = AudioStreamWAV.FORMAT_16_BITS if bits == 16 else AudioStreamWAV.FORMAT_8_BITS
	_cache[path] = wav
	return wav
